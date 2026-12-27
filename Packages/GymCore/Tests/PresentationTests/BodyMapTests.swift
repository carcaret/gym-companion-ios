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

    @Test("el recorte de la miniatura: abajo para la pierna, arriba para lo demás; los gemelos y el core, el suyo")
    func crops() {
        let crops: [MuscleGroup: BodyMap.Frame] = [
            .cuadriceps: BodyMap.lowerBody, .femoralGluteo: BodyMap.lowerBody, .piernas: BodyMap.lowerBody,
            .gemelos: BodyMap.calves, .core: BodyMap.core,
        ]
        for group in MuscleGroup.all + [.piernas] {
            #expect(BodyMap.crop(for: group) == crops[group] ?? BodyMap.upperBody, "\(group)")
        }
        #expect(BodyMap.crop(for: nil) == BodyMap.upperBody)
        #expect(BodyMap.upperBody == BodyMap.Frame(x: -38, y: 24, width: 76, height: 76))
        #expect(BodyMap.lowerBody == BodyMap.Frame(x: -38, y: 88, width: 76, height: 76))
    }

    // La miniatura de los gemelos casi no los enseñaba: el recorte de la pierna acaba donde empiezan
    // (captura de las piezas, 2026-12-27).
    @Test("el trazado de cada grupo cae entero dentro de su recorte, por los dos lados del cuerpo", arguments: MuscleGroup.all)
    func outlineInsideItsCrop(group: MuscleGroup) throws {
        let crop = BodyMap.crop(for: group)
        let muscle = try #require(BodyMap.muscles(on: BodyMap.side(for: group)).first { $0.group == group })
        for point in muscle.outline.points {
            for x in [point.x, -point.x] {
                #expect((crop.x...(crop.x + crop.width)).contains(x) && (crop.y...(crop.y + crop.height)).contains(point.y), "\(point)")
            }
        }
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
