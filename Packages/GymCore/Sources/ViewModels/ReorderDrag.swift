/// Lo que ocupa algo de arriba abajo en la pantalla.
public struct VerticalSpan: Hashable, Sendable {
    public let top: Double
    public let bottom: Double

    public init(top: Double, bottom: Double) {
        self.top = top
        self.bottom = bottom
    }

    var height: Double { bottom - top }
}

/// Las cuentas de ordenar una lista manteniendo pulsado: a qué puesto va lo que se arrastra y dónde
/// se pinta cada fila. No sabe qué son las filas ni las dibuja. Mientras se arrastra, todas miden lo
/// mismo (encogidas) y van arriba del todo, sin hueco; la levantada flota bajo el dedo (decisión del
/// usuario, 2026-12-25: alrededor del dedo quedaba vacío el sitio de la tarjeta abierta).
///
/// Si no caben, empieza con la levantada bajo el dedo y se desplaza al acercarlo a un borde.
public struct ReorderDrag<ID: Hashable & Sendable>: Sendable {
    /// Lo que se puede mover el dedo sin que cuente: hasta ahí, conserva su puesto.
    static var tremble: Double { 8 }
    /// Lo más deprisa que se desplaza, con el dedo en el borde.
    static var maxRowsPerSecond: Double { 8 }

    public let items: [ID]
    let source: Int
    let rowHeight: Double
    private let viewport: VerticalSpan
    private let start: Double
    private var finger: Double
    private var hasMoved = false
    private var isSettled = false
    /// Cuánto se ha desplazado la lista.
    private var scrolled: Double

    init?(items: [ID], lifting item: ID, rowHeight: Double, viewport: VerticalSpan, finger: Double) {
        guard let source = items.firstIndex(of: item), rowHeight > 0 else { return nil }
        self.items = items
        self.source = source
        self.rowHeight = rowHeight
        self.viewport = viewport
        self.finger = finger
        start = finger
        scrolled = 0
        scrolled = clampedScroll(slotCenter(source) - finger)
    }

    // MARK: - El dedo

    mutating func move(to finger: Double) {
        guard !isSettled else { return }
        self.finger = finger
        if abs(finger - start) > Self.tremble { hasMoved = true }
    }

    /// Soltada: encaja en su puesto y deja de seguir al dedo.
    mutating func settle() {
        isSettled = true
    }

    // MARK: - El puesto

    /// El puesto en el que quedaría al soltar: el que hay debajo del dedo.
    public var target: Int {
        guard hasMoved else { return source }
        let slot = ((finger - viewport.top + scrolled) / rowHeight).rounded(.down)
        return Int(min(max(slot, 0), Double(items.count - 1)))
    }

    /// Lo que daría `onMove` de SwiftUI (la posición antes de la que se suelta: una más, hacia
    /// abajo); `nil` si se queda donde estaba.
    var offset: Int? {
        if target == source { return nil }
        return target > source ? target + 1 : target
    }

    // MARK: - Dónde se pinta

    public func isLifted(_ item: ID) -> Bool { items[source] == item }

    /// El centro de una fila: la levantada, bajo el dedo; las demás, apartadas del hueco.
    public func center(of item: ID) -> Double {
        guard let index = items.firstIndex(of: item) else { return finger }
        if index == source { return isSettled ? slotCenter(target) : finger }
        if index > source, index <= target { return slotCenter(index - 1) }
        if index < source, index >= target { return slotCenter(index + 1) }
        return slotCenter(index)
    }

    private func slotCenter(_ slot: Int) -> Double {
        viewport.top + (Double(slot) + 0.5) * rowHeight - scrolled
    }

    // MARK: - Desplazar en los bordes

    /// Puntos por segundo, negativo hacia arriba: crece según el dedo se mete en la última fila que
    /// cabe por cada lado. Cero si no queda nada que enseñar por ahí.
    var scrollSpeed: Double {
        guard hasMoved, !isSettled else { return 0 }
        let below = min(max((finger - (viewport.bottom - rowHeight)) / rowHeight, 0), 1)
        let above = min(max((viewport.top + rowHeight - finger) / rowHeight, 0), 1)
        let speed = (below - above) * Self.maxRowsPerSecond * rowHeight
        return clampedScroll(scrolled + speed) == scrolled ? 0 : speed
    }

    mutating func scroll(elapsed seconds: Double) {
        scrolled = clampedScroll(scrolled + scrollSpeed * seconds)
    }

    private func clampedScroll(_ value: Double) -> Double {
        min(max(value, 0), max(0, Double(items.count) * rowHeight - viewport.height))
    }
}
