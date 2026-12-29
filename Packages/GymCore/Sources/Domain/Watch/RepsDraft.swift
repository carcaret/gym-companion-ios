/// Las reps de un ejercicio mientras se cambian en el dial del reloj (#156): se está en una serie, se puede
/// pasar a las de al lado y nada cuenta hasta que se guarda.
public struct RepsDraft: Hashable, Sendable {
    /// Lo que se puede poner en una serie; 0, una fallida.
    public static let range = 0...99

    /// La serie en la que se está, desde 0.
    public private(set) var series: Int
    private let original: [Int?]
    private var reps: [Int?]
    /// Lo que enseña una serie sin rellenar.
    private let targetReps: Int

    /// `nil` si no hay esa serie.
    public init?(reps: [Int?], targetReps: Int, series: Int) {
        guard reps.indices.contains(series) else { return nil }
        original = reps
        self.reps = reps
        self.targetReps = targetReps
        self.series = series
    }

    public var seriesCount: Int { reps.count }

    /// Las de la serie en la que se está; sin rellenar, el objetivo.
    public var current: Int { reps[series] ?? targetReps }

    public mutating func set(_ value: Int) {
        reps[series] = min(max(value, Self.range.lowerBound), Self.range.upperBound)
    }

    public var hasPrevious: Bool { series > 0 }
    public var hasNext: Bool { series < reps.count - 1 }

    public mutating func goToPrevious() {
        if hasPrevious { series -= 1 }
    }

    public mutating func goToNext() {
        if hasNext { series += 1 }
    }

    /// Cómo quedan todas al guardar. La serie en la que se está cuenta como vista: si estaba sin rellenar,
    /// se queda con lo que enseña el dial.
    public var result: [Int?] {
        var result = reps
        result[series] = current
        return result
    }

    public var hasChanges: Bool { result != original }
}
