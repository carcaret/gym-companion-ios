import Domain
import Testing

/// Lo que se ve del entreno sin abrir la app (#142).
@Suite("El entreno de un vistazo")
struct WorkoutGlanceTests {
    private let today = LocalDate("2026-03-10")
    private let times = WorkoutGlance.Times(workoutStartedAt: Moment(millisecondsSinceEpoch: 1000), restStartedAt: nil)

    private func data(completed: Bool = false) -> TrainingData {
        var data = TrainingData()
        data.catalog = Catalog([Exercise(id: "press", name: "Press")])
        data.routines = [Routine(id: "DIA1", name: "Día 1", exerciseIDs: ["press"]), Routine(id: "DIA2", name: "Día 2", exerciseIDs: [])]
        data.history = [Session(date: today, routineID: "DIA1", completed: completed, logs: [
            ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: [10, 9, 8], weight: 60),
        ])]
        return data
    }

    @Test("el entreno de hoy, con el ejercicio abierto y sus tiempos")
    func open() throws {
        let glance = try #require(data().workoutGlance(on: today, openExercise: "press", times: times))
        #expect(glance.date == today)
        #expect(glance.routineName == "Día 1")
        #expect(glance.routineID == "DIA1")
        #expect(glance.routineOrder == ["DIA1", "DIA2"])
        #expect(glance.exercise?.name == "Press")
        #expect(glance.exercise?.log.weight == 60)
        #expect(glance.times == times)
    }

    @Test("sin ninguno abierto, o con uno que ya no está en el entreno, sin ejercicio")
    func closed() {
        #expect(data().workoutGlance(on: today, openExercise: nil, times: times)?.exercise == nil)
        #expect(data().workoutGlance(on: today, openExercise: "remo", times: times)?.exercise == nil)
    }

    @Test("terminado o de otro día, nada")
    func none() {
        #expect(data(completed: true).workoutGlance(on: today, openExercise: "press", times: times) == nil)
        #expect(data().workoutGlance(on: today.adding(days: 1), openExercise: "press", times: times) == nil)
    }
}
