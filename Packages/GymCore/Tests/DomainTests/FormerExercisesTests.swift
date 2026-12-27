import Domain
import Testing

@Suite("Ejercicios antiguos")
struct FormerExercisesTests {
    private func data(routine: [ExerciseID], _ history: [Session]) -> TrainingData {
        TrainingData(
            catalog: Catalog([exercise("press", "Press"), exercise("curl", "Curl"), exercise("remo", "Remo"), exercise("nuevo", "Nuevo")]),
            routines: [Routine(id: .day1, name: "Día 1", exerciseIDs: routine)], history: history
        )
    }

    private func done(_ date: LocalDate, _ ids: ExerciseID...) -> Session {
        makeSession(date, completed: true, logs: ids.map { makeLog($0, actual: [10, 10, 10]) })
    }

    private let history: [Session] = [
        makeSession("2026-03-02", completed: true, logs: [makeLog("curl"), makeLog("press"), makeLog("remo")]),
        makeSession("2026-04-06", completed: true, logs: [makeLog("curl"), makeLog("press")]),
    ]

    @Test("los que tienen historial y no están en ninguna rutina, con su última vez, la más reciente primero")
    func former() {
        let former = data(routine: ["press"], history).formerExercises()
        #expect(former.map(\.log.exerciseID) == ["curl", "remo"])
        #expect(former.map(\.date) == ["2026-04-06", "2026-03-02"])
    }

    @Test("el mismo día, por nombre")
    func sameDay() {
        #expect(data(routine: [], [done("2026-03-02", "remo", "curl")]).formerExercises().map(\.log.exerciseID) == ["curl", "remo"])
    }

    @Test("en el catálogo y sin historial no sale; al volver a una rutina deja de serlo")
    func notFormer() {
        #expect(!data(routine: [], history).formerExercises().contains { $0.log.exerciseID == "nuevo" })
        #expect(data(routine: ["press", "curl", "remo"], history).formerExercises().isEmpty)
    }

    @Test("las veces que se saltó no son la última vez")
    func skipped() {
        let skipped = makeSession("2026-05-04", completed: true, logs: [makeLog("curl", skipped: true)])
        #expect(data(routine: ["press", "remo"], history + [skipped]).formerExercises().map(\.date) == ["2026-04-06"])
    }

    @Test("la última sesión de cada ejercicio, terminada y sin saltar")
    func latest() {
        let latest = (history + [makeSession("2026-05-04", logs: [makeLog("curl")])]).latestSessions()
        #expect(latest.mapValues(\.date) == ["curl": "2026-04-06", "press": "2026-04-06", "remo": "2026-03-02"])
    }
}
