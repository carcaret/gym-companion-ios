import Domain
import Foundation
import Presentation
import Testing

/// Lo que se lee en la pantalla de bloqueo y en la Dynamic Island (#142).
@Suite("La pantalla de bloqueo")
struct WorkoutActivityContentTests {
    private let start = Moment(millisecondsSinceEpoch: 1_798_455_600_000)
    private var startDate: Date { Date(timeIntervalSince1970: 1_798_455_600) }

    private func content(
        weight: Double = 60, skipped: Bool = false, hasExercise: Bool = true, workoutStarted: Bool = true, resting: Bool = false
    ) -> WorkoutActivityContent {
        let log = ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: [10, 10, 8], weight: weight, skipped: skipped)
        return WorkoutActivityContent(WorkoutGlance(
            date: "2026-12-28", routineName: "Full Body - Día 2", routineID: "DIA2", routineOrder: ["DIA1", "DIA2"],
            exercise: hasExercise ? WorkoutGlance.Exercise(name: "Press", log: log) : nil,
            times: WorkoutGlance.Times(workoutStartedAt: workoutStarted ? start : nil, restStartedAt: resting ? start + .seconds(600) : nil)
        ))
    }

    @Test("el día y su color, el ejercicio, su peso y sus reps")
    func exercise() {
        let content = content()
        #expect(content.title == "Día 2")
        #expect(content.day == .day2)
        #expect(content.heading == "Press")
        #expect(content.detail == "60 kg · 10·10·8")
    }

    @Test("sin peso, solo las reps; saltado, lo dice")
    func otherExercises() {
        #expect(content(weight: 0).detail == "10·10·8")
        #expect(content(skipped: true).detail == "Saltado")
    }

    @Test("con todos cerrados, el día y que hay un entreno en curso")
    func noExercise() {
        #expect(content(hasExercise: false).heading == "Día 2")
        #expect(content(hasExercise: false).detail == "Entreno en curso")
    }

    @Test("sin descanso, el tiempo del entreno, sin barra, y «Descansar»")
    func workoutTime() throws {
        let content = content()
        let clock = try #require(content.clock(restIsOver: false))
        #expect(clock.interval.lowerBound == startDate)
        #expect(clock.interval.upperBound == startDate + 8 * 3600)
        #expect(clock.fill == nil)
        #expect(!content.isResting(restIsOver: false))
        #expect(content.restEnds == nil)
        #expect(content.restAction(restIsOver: false) == "Descansar")
    }

    @Test("descansando, el tiempo del descanso, que para a 2:30, la barra hasta 1:30 y «Seguir»")
    func restTime() throws {
        let content = content(resting: true)
        let rest = startDate + 600
        let clock = try #require(content.clock(restIsOver: false))
        #expect(clock.interval == rest...(rest + 150))
        #expect(clock.fill == rest...(rest + 90))
        #expect(content.isResting(restIsOver: false))
        #expect(content.restEnds == rest + 150)
        #expect(content.restAction(restIsOver: false) == "Seguir")
    }

    @Test("pasado el descanso, sin que la app lo diga, vuelve el tiempo del entreno")
    func restIsOver() {
        let content = content(resting: true)
        #expect(!content.isResting(restIsOver: true))
        #expect(content.clock(restIsOver: true)?.interval.lowerBound == startDate)
        #expect(content.restAction(restIsOver: true) == "Descansar")
    }

    @Test("sin saber cuándo empezó el entreno, no se inventa: solo sale el descanso")
    func unknownStart() {
        #expect(content(workoutStarted: false).clock(restIsOver: false) == nil)
        #expect(content(workoutStarted: false, resting: true).clock(restIsOver: false) != nil)
        #expect(content(workoutStarted: false, resting: true).clock(restIsOver: true) == nil)
    }

    @Test("llega igual a la extensión que lo pinta")
    func coding() throws {
        for content in [content(resting: true), content(hasExercise: false, workoutStarted: false)] {
            let data = try JSONEncoder().encode(content)
            #expect(try JSONDecoder().decode(WorkoutActivityContent.self, from: data) == content)
        }
    }
}
