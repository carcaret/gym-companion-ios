import Presentation
import SwiftUI
import ViewModels

// Ordenar una lista manteniendo pulsado, con las filas encogidas mientras se arrastra. Vale para
// cualquier lista: las cuentas están en `ReorderModel` y cada pantalla dice cómo es su fila encogida.
// La lista no se toca: la tapa una capa, y al quitarla sigue como estaba (lo abierto, abierto).

extension View {
    /// Una fila de la lista que se puede arrastrar. `move` recibe lo mismo que `onMove`.
    func reorderable<ID: Hashable & Sendable>(
        _ id: ID, among items: [ID], rowHeight: CGFloat, in reorder: ReorderModel<ID>, move: @escaping (Int, Int) async -> Void
    ) -> some View {
        modifier(ReorderableRow(id: id, items: items, rowHeight: rowHeight, reorder: reorder, move: move))
    }

    /// Las filas encogidas, encima de la lista mientras se arrastra.
    func reorderLayer<ID: Hashable & Sendable, Row: View>(
        _ reorder: ReorderModel<ID>, items: [ID], rowHeight: CGFloat, @ViewBuilder row: @escaping (ID) -> Row
    ) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
            reorder.viewport = VerticalSpan(top: $0.minY, bottom: $0.maxY)
        }
        .overlay {
            if reorder.isDragging {
                ReorderLayer(reorder: reorder, rowHeight: rowHeight, row: row)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .onChange(of: items) { reorder.itemsChanged(to: items) }
        .sensoryFeedback(.impact, trigger: reorder.isDragging) { _, isDragging in isDragging }
    }
}

private struct ReorderableRow<ID: Hashable & Sendable>: ViewModifier {
    let id: ID
    let items: [ID]
    let rowHeight: CGFloat
    let reorder: ReorderModel<ID>
    let move: (Int, Int) async -> Void
    @State private var holdAreas = HoldAreas()

    func body(content: Content) -> some View {
        content
            .environment(\.holdAreas, holdAreas)
            // Sin sus botones mientras se arrastra: si no, soltar cuenta también como un toque.
            .disabled(reorder.isDragging)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                reorder.place(id, at: VerticalSpan(top: $0.minY, bottom: $0.maxY))
            }
            .onDisappear { reorder.place(id, at: nil) }
            // En cada fila y no en la lista: así se sabe cuál es sin buscarla por su sitio.
            .gesture(HoldAndDragGesture(
                excluded: holdAreas,
                began: { reorder.lift(id, among: items, rowHeight: rowHeight, at: $0) },
                moved: { reorder.move(to: $0) },
                ended: { Task { await reorder.drop(move) } },
                cancelled: { reorder.cancel() }
            ))
    }
}

private struct ReorderLayer<ID: Hashable & Sendable, Row: View>: View {
    @Environment(\.look) private var look
    let reorder: ReorderModel<ID>
    let rowHeight: CGFloat
    @ViewBuilder let row: (ID) -> Row
    /// Al aparecer, las filas están donde sus tarjetas; un instante después, encogidas.
    @State private var isCollapsed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(look.background)
                if let drag = reorder.drag {
                    let top = proxy.frame(in: .global).minY
                    ForEach(drag.items, id: \.self) { item in
                        let isLifted = drag.isLifted(item)
                        let center = isCollapsed || isLifted ? drag.center(of: item) : reorder.startCenter(of: item)
                        row(item)
                            .frame(height: rowHeight)
                            .scaleEffect(isLifted ? 1.03 : 1)
                            .shadow(color: .black.opacity(isLifted ? 0.5 : 0), radius: 12, y: 4)
                            .position(x: proxy.size.width / 2, y: center - top)
                            .zIndex(isLifted ? 1 : 0)
                            // La levantada va con el dedo, sin animación.
                            .animation(isLifted ? nil : animation, value: drag.target)
                    }
                }
            }
            .clipped()
        }
        .onAppear { withAnimation(animation) { isCollapsed = true } }
        .sensoryFeedback(.selection, trigger: reorder.drag?.target) { old, new in old != nil && new != nil }
        .task(id: reorder.isScrolling) { await scroll() }
    }

    private var animation: Animation? { reduceMotion ? nil : .snappy }

    /// Con el dedo quieto en un borde, la lista sigue desplazándose.
    private func scroll() async {
        let clock = ContinuousClock()
        var last = clock.now
        while reorder.isScrolling, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16))
            let now = clock.now
            reorder.scroll(elapsed: (now - last) / .seconds(1))
            last = now
        }
    }
}
