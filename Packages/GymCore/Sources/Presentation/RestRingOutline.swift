import Foundation

/// El aro del descanso en el reloj: el borde de la pantalla, desde el centro de arriba y en el sentido de las
/// agujas, menos dos huecos a la altura del pulso y de la hora, donde se montaba (decisión del usuario,
/// 2026-12-28, sobre un dibujo: el hueco, el mínimo). Los tramos van en 0…1 de la vuelta entera, para que el
/// descanso avance igual que sin huecos.
public struct RestRingOutline: Hashable, Sendable {
    public let width: Double
    public let height: Double
    /// Las esquinas.
    public let radius: Double

    public init(width: Double, height: Double, radius: Double) {
        self.width = width
        self.height = height
        self.radius = min(radius, width / 2, height / 2)
    }

    /// Lo que se ve, sin las dos esquinas de arriba entre las alturas de `gap`, contadas desde el borde de arriba.
    public func segments(gap: ClosedRange<Double>) -> [ClosedRange<Double>] {
        guard length > 0 else { return [] }
        let start = position(atHeight: gap.lowerBound), end = position(atHeight: gap.upperBound)
        return [0...start, end...(1 - end), (1 - start)...1]
    }

    /// Lo lleno de `segment` cuando el descanso va por `progress`; `nil`, aún no ha llegado.
    public static func filled(_ segment: ClosedRange<Double>, progress: Double) -> ClosedRange<Double>? {
        progress > segment.lowerBound ? segment.lowerBound...min(segment.upperBound, progress) : nil
    }

    private var length: Double { 2 * (width + height) - 8 * radius + 2 * .pi * radius }

    /// En la esquina de arriba a la derecha.
    private func position(atHeight height: Double) -> Double {
        let angle = radius > 0 ? acos(min(1, max(0, 1 - height / radius))) : 0
        return (width / 2 - radius + radius * angle) / length
    }
}
