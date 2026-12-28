import Foundation
import Presentation
import Testing

@Suite("El aro del descanso")
struct RestRingOutlineTests {
    private let outline = RestRingOutline(width: 200, height: 240, radius: 46)

    @Test("tres tramos: el de arriba, a los dos lados del centro, y el del resto, iguales a izquierda y derecha")
    func symmetric() throws {
        let segments = outline.segments(gap: 9.5...27)
        try #require(segments.count == 3)
        #expect(segments[0].lowerBound == 0)
        #expect(segments[2].upperBound == 1)
        #expect(abs(segments[0].upperBound + segments[2].lowerBound - 1) < 1e-9)
        #expect(abs(segments[1].lowerBound + segments[1].upperBound - 1) < 1e-9)
    }

    @Test("el hueco está en la curva, a esas alturas")
    func heights() {
        let quarter: Double = 23 * Double.pi
        let length: Double = 512 + 4 * quarter
        // Toda la curva: de donde acaba la recta de arriba a donde empieza la del lado.
        let whole = outline.segments(gap: 0...46)
        #expect(abs(whole[0].upperBound - 54 / length) < 1e-9)
        #expect(abs(whole[1].lowerBound - (54 + quarter) / length) < 1e-9)
        // El hueco de verdad quita menos del 3 % por lado.
        let segments = outline.segments(gap: 9.5...27)
        #expect(segments[1].lowerBound - segments[0].upperBound < 0.03)
    }

    @Test("cada tramo se llena cuando le toca; por el hueco no se ve")
    func filled() {
        #expect(RestRingOutline.filled(0.2...0.8, progress: 0.1) == nil)
        #expect(RestRingOutline.filled(0.2...0.8, progress: 0.2) == nil)
        #expect(RestRingOutline.filled(0.2...0.8, progress: 0.5) == 0.2...0.5)
        #expect(RestRingOutline.filled(0.2...0.8, progress: 1) == 0.2...0.8)
    }
}
