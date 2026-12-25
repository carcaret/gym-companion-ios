import Observation

/// Ordenar cualquier lista manteniendo pulsado: qué se arrastra (`ReorderDrag`), de dónde salen las
/// filas al encogerse y cuándo se acaba. La vista le dice dónde está cada fila y qué hace el dedo.
@MainActor
@Observable
public final class ReorderModel<ID: Hashable & Sendable> {
    public private(set) var drag: ReorderDrag<ID>?
    /// Aparte de `drag`, que cambia con cada movimiento del dedo: las filas de la lista solo miran
    /// si se está arrastrando.
    public private(set) var isDragging = false
    /// La parte de la pantalla que ocupa la lista.
    @ObservationIgnored public var viewport = VerticalSpan(top: 0, bottom: 0)
    /// Dónde está cada fila que la lista pinta. Sin observar: cambia al desplazar.
    @ObservationIgnored private var rows: [ID: VerticalSpan] = [:]
    @ObservationIgnored private var startCenters: [ID: Double] = [:]
    @ObservationIgnored private var isDropping = false

    public init() {}

    /// `nil` cuando la lista deja de pintarla: su último sitio ya no vale.
    public func place(_ item: ID, at span: VerticalSpan?) {
        rows[item] = span
    }

    public func lift(_ item: ID, among items: [ID], rowHeight: Double, at finger: Double) {
        guard drag == nil, let lifted = ReorderDrag(items: items, lifting: item, rowHeight: rowHeight, viewport: viewport, finger: finger) else { return }
        startCenters = centers(of: items, rowHeight: rowHeight)
        drag = lifted
        isDragging = true
    }

    public func move(to finger: Double) {
        drag?.move(to: finger)
    }

    /// Si hay que ir desplazando la lista porque el dedo está en un borde.
    public var isScrolling: Bool { drag.map { $0.scrollSpeed != 0 } ?? false }

    public func scroll(elapsed seconds: Double) {
        drag?.scroll(elapsed: seconds)
    }

    /// Soltar. `move` recibe lo mismo que `onMove` de SwiftUI, y hasta que acaba no se quita la capa
    /// de encima: antes, se veía un momento la lista en el orden antiguo (vídeo del CI, 2026-12-25).
    public func drop(_ move: (_ source: Int, _ offset: Int) async -> Void) async {
        guard let dropped = drag, !isDropping else { return }
        if let offset = dropped.offset {
            isDropping = true
            drag?.settle()
            await move(dropped.source, offset)
            isDropping = false
        }
        end()
    }

    /// El sistema corta el gesto (una llamada): todo se queda como estaba.
    public func cancel() {
        guard !isDropping else { return }
        end()
    }

    /// La lista ha cambiado por otro lado: lo que se arrastraba ya no vale.
    public func itemsChanged(to items: [ID]) {
        guard let drag, drag.items != items else { return }
        cancel()
    }

    /// De dónde sale cada fila al encogerse: de la cabecera de su tarjeta.
    public func startCenter(of item: ID) -> Double {
        startCenters[item] ?? drag?.center(of: item) ?? 0
    }

    private func end() {
        drag = nil
        isDragging = false
    }

    /// Las que la lista no pinta, una detrás de otra a continuación de la última que se ve antes que
    /// ellas o, si no hay, antes de la primera.
    private func centers(of items: [ID], rowHeight: Double) -> [ID: Double] {
        var centers: [ID: Double] = [:]
        var next: Double?
        for item in items {
            if let row = rows[item] {
                centers[item] = row.top + rowHeight / 2
                next = row.bottom
            } else if let top = next {
                centers[item] = top + rowHeight / 2
                next = top + rowHeight
            }
        }
        if let first = items.firstIndex(where: { rows[$0] != nil }), let top = rows[items[first]]?.top {
            for index in 0..<first {
                centers[items[index]] = top - (Double(first - index) - 0.5) * rowHeight
            }
        }
        return centers
    }
}
