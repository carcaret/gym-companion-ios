import Domain
import Foundation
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

    @Test("el recorte de la miniatura: abajo para la pierna, arriba para lo demás; los brazos, los gemelos y el core, el suyo")
    func crops() {
        let crops: [MuscleGroup: BodyMap.Frame] = [
            .cuadriceps: BodyMap.lowerBody, .femoralGluteo: BodyMap.lowerBody, .piernas: BodyMap.lowerBody,
            .biceps: BodyMap.arms, .triceps: BodyMap.arms, .gemelos: BodyMap.calves, .core: BodyMap.core,
        ]
        for group in MuscleGroup.all + [.piernas] {
            #expect(BodyMap.crop(for: group) == crops[group] ?? BodyMap.upperBody, "\(group)")
        }
        #expect(BodyMap.crop(for: nil) == BodyMap.upperBody)
        #expect(BodyMap.upperBody == BodyMap.Frame(x: -38, y: 24, width: 76, height: 76))
        #expect(BodyMap.lowerBody == BodyMap.Frame(x: -38, y: 88, width: 76, height: 76))
    }

    // La miniatura de los gemelos casi no los enseñaba: el recorte de la pierna acaba donde empiezan
    // (captura de las piezas, 2026-12-27). Y al bíceps y al tríceps el círculo les cortaba la punta de
    // abajo, aunque cabían en el cuadrado (2026-12-31).
    @Test("el trazado de cada grupo cae entero dentro del círculo de su miniatura, por los dos lados del cuerpo", arguments: MuscleGroup.all)
    func outlineInsideItsCrop(group: MuscleGroup) throws {
        let crop = BodyMap.crop(for: group)
        let muscle = try #require(BodyMap.muscles(on: BodyMap.side(for: group)).first { $0.group == group })
        let center = Outline.Point(x: crop.x + crop.width / 2, y: crop.y + crop.height / 2)
        // Con los de control dentro, la curva también lo está: un círculo es convexo.
        for point in muscle.outline.controlPolygon {
            for x in [point.x, -point.x] {
                #expect(hypot(x - center.x, point.y - center.y) <= min(crop.width, crop.height) / 2, "\(point)")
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

    // La escala es la de las barras: el mismo grupo no puede salir a medias en una y lleno en el otro
    // (#137).
    @Test("la intensidad del trabajo sigue la escala de las barras, y por debajo de la franja queda claramente más apagada", arguments: [25.0, 40])
    func workLevel(scale: Double) {
        func level(_ perWeek: Double) -> Double { BodyMap.level(perWeek: perWeek, scale: scale, reference: 10...20) }
        #expect(level(0) == 0)
        #expect(level(scale) == 1)
        #expect(level(scale * 2) == 1)
        #expect(level(10) - level(9.9) > 0.3)
        let levels = stride(from: 0.5, through: scale, by: 0.5).map(level)
        #expect(levels == levels.sorted())
        #expect(levels.allSatisfy { (0.25...1).contains($0) })
    }

    @Test("los niveles de unos grupos salen de sus series por semana, en la escala del mayor; el que no tiene grupo, no", arguments: [8, 31.0 / 7])
    func levels(weeks: Double) {
        func exercise(_ id: ExerciseID, _ group: MuscleGroup?) -> Exercise { Exercise(id: id, name: id.rawValue, group: group, secondaryGroups: []) }
        func log(_ id: ExerciseID, _ series: Int) -> ExerciseLog { ExerciseLog(exerciseID: id, series: series, targetReps: 10, actualReps: [], weight: 10) }
        let data = TrainingData(
            catalog: Catalog([exercise("remo", .espalda), exercise("curl", .biceps), exercise("raro", nil)]), routines: [],
            history: [Session(date: "2026-06-19", routineID: "DIA1", completed: true, logs: [log("remo", 240), log("curl", 40), log("raro", 8)])]
        )
        func level(_ series: Double) -> Double {
            BodyMap.level(perWeek: series / weeks, scale: GroupSets.scale(largestPerWeek: 240 / weeks), reference: 10...20)
        }
        #expect(BodyMap.levels(of: data.groupSets(anchor: "2026-06-19"), weeks: weeks) == [.espalda: level(240), .biceps: level(40)])
    }

    @Test("se pintan todos los grupos que se pueden elegir y la pierna entera de los datos antiguos; los demás, no")
    func draws() {
        #expect((MuscleGroup.all + [.piernas]).allSatisfy { BodyMap.draws($0) })
        #expect(!BodyMap.draws("otro"))
        #expect(!BodyMap.draws(nil))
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

    /// Todos los puntos, también los de control.
    var controlPolygon: [Point] {
        commands.flatMap { command -> [Point] in
            switch command {
            case .move(let point), .line(let point): [point]
            case .curve(let point, let control1, let control2): [control1, control2, point]
            case .close: []
            }
        }
    }
}
