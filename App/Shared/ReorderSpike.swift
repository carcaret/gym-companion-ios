import SwiftUI
import UIKit

// PRUEBA de usar y tirar (no va a master): ordenar una lista manteniendo pulsado. La lista no se
// toca: mientras se arrastra la tapa una capa con las filas encogidas, colocadas para que la que se
// ha cogido quede bajo el dedo.

struct ReorderSpikeDrag {
    let source: Int
    let count: Int
    let rowHeight: CGFloat
    let origin: CGFloat
    var finger: CGFloat

    init(source: Int, count: Int, rowHeight: CGFloat, finger: CGFloat) {
        self.source = source
        self.count = count
        self.rowHeight = rowHeight
        self.finger = finger
        origin = finger - (CGFloat(source) + 0.5) * rowHeight
    }

    var target: Int { min(max(Int(((finger - origin) / rowHeight).rounded(.down)), 0), count - 1) }

    /// El centro de una fila que no es la cogida, con el hueco ya abierto en `target`.
    func center(of index: Int) -> CGFloat {
        var slot = index
        if index > source, index <= target { slot -= 1 }
        if index < source, index >= target { slot += 1 }
        return origin + (CGFloat(slot) + 0.5) * rowHeight
    }
}

struct HoldAndDragGesture: UIGestureRecognizerRepresentable {
    let began: (CGPoint) -> Void
    let moved: (CGPoint) -> Void
    let ended: (Bool) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        // Con los botones de la tarjeta, sí; con desplazar y deslizar, no.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.4
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let point = context.converter.location(in: .global)
        switch recognizer.state {
        case .began: began(point)
        case .changed: moved(point)
        case .ended: ended(true)
        case .cancelled, .failed: ended(false)
        default: break
        }
    }
}

/// Cada fila lleva su gesto: así se sabe cuál se coge sin mirar posiciones (las de las filas que la
/// lista ya no pinta se quedan viejas). Mientras se arrastra, sus botones están apagados: soltar no
/// cuenta como toque.
struct ReorderSpikeRow: ViewModifier {
    let index: Int
    let count: Int
    let rowHeight: CGFloat
    @Binding var frames: [Int: CGRect]
    @Binding var drag: ReorderSpikeDrag?
    let move: (Int, Int) -> Void

    func body(content: Content) -> some View {
        content
            .disabled(drag != nil)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames[index] = $0 }
            .onDisappear { frames[index] = nil }
            .gesture(HoldAndDragGesture(
                began: { drag = ReorderSpikeDrag(source: index, count: count, rowHeight: rowHeight, finger: $0.y) },
                moved: { drag?.finger = $0.y },
                ended: { completed in
                    if completed, let drag, drag.target != drag.source { move(drag.source, drag.target) }
                    drag = nil
                }))
    }
}

struct ReorderSpikeModifier<Row: View>: ViewModifier {
    let count: Int
    let frames: [Int: CGRect]
    let rowHeight: CGFloat
    @ViewBuilder let row: (Int) -> Row
    @Binding var drag: ReorderSpikeDrag?
    /// Un instante después de levantar: las filas van de donde estaban sus tarjetas a encogidas.
    @State private var isCollapsed = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if let drag { layer(drag).allowsHitTesting(false).accessibilityHidden(true) }
            }
            .onChange(of: drag == nil) { _, isIdle in
                isCollapsed = false
                if !isIdle { withAnimation(.snappy) { isCollapsed = true } }
            }
            .sensoryFeedback(.impact, trigger: drag == nil) { _, isIdle in !isIdle }
            .sensoryFeedback(.selection, trigger: drag?.target)
    }

    private func layer(_ drag: ReorderSpikeDrag) -> some View {
        GeometryReader { proxy in
            let top = proxy.frame(in: .global).minY
            ZStack(alignment: .top) {
                Theme.background
                ForEach(0..<count, id: \.self) { index in
                    let isLifted = index == drag.source
                    let started = frames[index].map { $0.minY + rowHeight / 2 } ?? drag.center(of: index)
                    let center = isLifted ? drag.finger : (isCollapsed ? drag.center(of: index) : started)
                    row(index)
                        .frame(height: rowHeight)
                        .scaleEffect(isLifted ? 1.03 : 1)
                        .shadow(color: .black.opacity(isLifted ? 0.5 : 0), radius: 12, y: 4)
                        .position(x: proxy.size.width / 2, y: center - top)
                        .zIndex(isLifted ? 1 : 0)
                        .animation(isLifted ? nil : .snappy, value: drag.target)
                }
            }
            .clipped()
        }
    }
}
