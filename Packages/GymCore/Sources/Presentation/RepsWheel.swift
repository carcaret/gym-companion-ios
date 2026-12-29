import Domain

/// La rueda del dial de las reps del reloj (#156): el número elegido en el centro y los de al lado asomando, el
/// mayor arriba y el menor abajo. Entre dos números, `position` va con decimales.
public struct RepsWheel: Hashable, Sendable {
    /// De un número al siguiente, en puntos.
    public static let rowHeight = 32.0
    /// El tamaño de un número que asoma, respecto al elegido.
    public static let edgeScale = 0.42

    public let position: Double

    /// Sin salirse de lo que se puede poner (`RepsDraft.range`).
    public init(position: Double) {
        self.position = min(max(position, Double(RepsDraft.range.lowerBound)), Double(RepsDraft.range.upperBound))
    }

    public var reps: Int { Int(position.rounded()) }

    /// Los que se ven: el elegido, los de al lado y uno más por si está a medio camino.
    public var visible: [Int] {
        (reps - 2...reps + 2).filter(RepsDraft.range.contains)
    }

    /// Lo que baja `number` desde el centro; negativo, por encima.
    public func offset(of number: Int) -> Double {
        (position - Double(number)) * Self.rowHeight
    }

    /// De 1 en el centro a `edgeScale` desde el de al lado.
    public func scale(of number: Int) -> Double {
        let distance = min(abs(position - Double(number)), 1)
        return (1 - distance) + distance * Self.edgeScale
    }

    /// La rueda sigue al dedo: tirar hacia abajo trae el de arriba, que es el mayor.
    public func dragged(by translation: Double) -> RepsWheel {
        RepsWheel(position: position + translation / Self.rowHeight)
    }

    /// Al soltar, en el número más cercano.
    public var settled: RepsWheel { RepsWheel(position: Double(reps)) }
}
