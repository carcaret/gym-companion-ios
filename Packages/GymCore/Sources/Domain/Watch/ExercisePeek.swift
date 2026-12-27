/// Mirar otro ejercicio con la corona mientras se descansa: se ve durante `duration` desde el último
/// giro y después vuelve el que se está haciendo, que no cambia. Como `RestTimer`, en tiempo del
/// entreno.
public struct ExercisePeek: Hashable, Sendable {
    public static let duration: Duration = .seconds(4)

    private struct Look: Hashable {
        let index: Int
        let at: Duration
    }

    private var last: Look?

    public init() {}

    /// La posición del que se mira, si aún se mira alguno.
    public func index(at now: Duration) -> Int? {
        guard let last, now - last.at < Self.duration else { return nil }
        return last.index
    }

    /// Un giro de la corona: vuelve a contar.
    public mutating func look(at index: Int, now: Duration) {
        last = Look(index: index, at: now)
    }

    public mutating func end() {
        last = nil
    }
}
