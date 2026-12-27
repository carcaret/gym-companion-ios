import Domain
import Presentation
import Testing

/// El dibujo del cuerpo (#130): qué lado y qué recorte toca a cada grupo, y qué músculos se pintan.
@Suite("Dibujo del cuerpo")
struct BodyMapTests {
    @Test("cada grupo que se puede elegir tiene su trazado en el lado en el que se enseña", arguments: MuscleGroup.all)
    func everyGroupIsDrawn(group: MuscleGroup) {
        #expect(BodyMap.muscles(on: BodyMap.side(for: group)).contains { $0.group == group })
    }

    @Test("de espaldas: espalda, tríceps, femoral y glúteo, y gemelos; de frente, los demás")
    func sides() {
        #expect(MuscleGroup.all.filter { BodyMap.side(for: $0) == .back } == [.espalda, .triceps, .femoralGluteo, .gemelos])
        #expect(BodyMap.side(for: .piernas) == .front)
        #expect(BodyMap.side(for: nil) == .front)
        #expect(BodyMap.side(for: "cuello") == .front)
    }

    @Test("el recorte de la miniatura: abajo para la pierna, arriba para lo demás")
    func crops() {
        let legs: [MuscleGroup] = [.cuadriceps, .femoralGluteo, .gemelos, .piernas]
        for group in MuscleGroup.all + [.piernas] {
            #expect(BodyMap.crop(for: group) == (legs.contains(group) ? BodyMap.lowerBody : BodyMap.upperBody), "\(group)")
        }
        #expect(BodyMap.crop(for: nil) == BodyMap.upperBody)
        #expect(BodyMap.upperBody == BodyMap.Frame(x: -38, y: 24, width: 76, height: 76))
        #expect(BodyMap.lowerBody == BodyMap.Frame(x: -38, y: 88, width: 76, height: 76))
    }

    @Test("los músculos de cada lado: los hombros y los gemelos, en los dos")
    func musclesOfEachSide() {
        #expect(Set(BodyMap.muscles(on: .front).map(\.group)) == [.pecho, .hombros, .biceps, .core, .cuadriceps, .gemelos])
        #expect(Set(BodyMap.muscles(on: .back).map(\.group)) == [.hombros, .triceps, .espalda, .femoralGluteo, .gemelos])
    }

    @Test("la pierna entera de los datos antiguos pinta cuádriceps y femoral")
    func oldLegs() {
        let levels: [MuscleGroup: Double] = [.piernas: 1]
        #expect(BodyMap.level(of: .cuadriceps, in: levels) == 1)
        #expect(BodyMap.level(of: .femoralGluteo, in: levels) == 1)
        #expect(BodyMap.level(of: .gemelos, in: levels) == nil)
    }

    @Test("un músculo se pinta con su nivel; con la pierna entera además, con el más alto de los dos")
    func levels() {
        #expect(BodyMap.level(of: .pecho, in: [.pecho: 0.4]) == 0.4)
        #expect(BodyMap.level(of: .pecho, in: [.espalda: 1]) == nil)
        #expect(BodyMap.level(of: .cuadriceps, in: [.cuadriceps: 0.3, .piernas: 0.6]) == 0.6)
    }

    @Test("sin nivel (0) el músculo queda sin resaltar")
    func zero() {
        #expect(BodyMap.level(of: .pecho, in: [.pecho: 0]) == nil)
    }

    @Test("cada trazado es una figura cerrada en la mitad derecha del lienzo")
    func outlines() {
        let outlines = [BodyMap.silhouette] + BodySide.allCases.flatMap { BodyMap.muscles(on: $0) }.map(\.outline)
        #expect(outlines.count == 12)
        for outline in outlines {
            #expect(outline.commands.last == .close)
            for point in outline.points {
                #expect((0...46).contains(point.x) && (0...212).contains(point.y), "\(point)")
            }
        }
    }
}

private extension Outline {
    /// Todos los puntos por los que pasa, sin los de control.
    var points: [Point] {
        commands.compactMap { command in
            switch command {
            case .move(let point), .line(let point), .curve(let point, _, _): point
            case .close: nil
            }
        }
    }
}
