import Domain
import Testing

/// El día que toca: el siguiente, en la rotación de las rutinas, al último entreno hecho (#131).
@Suite("Día que toca")
struct RotationTests {
    private let today: LocalDate = "2026-12-14"

    private func data(_ history: [Session], empty: Set<RoutineID> = []) -> TrainingData {
        let routines = Routine.defaults.map { Routine(id: $0.id, name: $0.name, exerciseIDs: empty.contains($0.id) ? [] : ["press"]) }
        return TrainingData(routines: routines, history: history)
    }

    private func done(_ date: LocalDate, _ routine: RoutineID) -> Session {
        makeSession(date, routine: routine, completed: true)
    }

    @Test("sin historial, el Día 1")
    func empty() {
        #expect(data([]).dueRoutine(on: today) == .day1)
    }

    @Test("el siguiente al último, y del 3 se vuelve al 1", arguments: [
        (RoutineID.day1, RoutineID.day2), (.day2, .day3), (.day3, .day1),
    ])
    func rotation(last: RoutineID, next: RoutineID) {
        #expect(data([done("2026-12-11", last)]).dueRoutine(on: today) == next)
    }

    @Test("manda la fecha, no el orden del historial")
    func unsorted() {
        #expect(data([done("2026-12-11", .day2), done("2026-12-09", .day1)]).dueRoutine(on: today) == .day3)
    }

    @Test("una rutina que ya no existe no cuenta: sigue desde la última que existe")
    func removedRoutine() {
        #expect(data([done("2026-12-09", .day1), done("2026-12-11", "VIEJA")]).dueRoutine(on: today) == .day2)
        #expect(data([done("2026-12-11", "VIEJA")]).dueRoutine(on: today) == .day1)
    }

    @Test("una rutina sin ejercicios se salta")
    func emptyRoutine() {
        #expect(data([done("2026-12-11", .day1)], empty: [.day2]).dueRoutine(on: today) == .day3)
        #expect(data([], empty: [.day1]).dueRoutine(on: today) == .day2)
        #expect(data([done("2026-12-11", .day1)], empty: [.day2, .day3]).dueRoutine(on: today) == .day1)
    }

    @Test("con todas vacías (la app recién instalada), la siguiente igualmente")
    func allEmpty() {
        #expect(TrainingData().dueRoutine(on: today) == .day1)
        #expect(data([done("2026-12-11", .day1)], empty: [.day1, .day2, .day3]).dueRoutine(on: today) == .day2)
    }

    @Test("sin rutinas no toca ninguna")
    func noRoutines() {
        #expect(TrainingData(routines: []).dueRoutine(on: today) == nil)
    }

    @Test("con un entreno en curso, el suyo")
    func active() {
        let session = makeSession(today, routine: .day1, completed: false)
        #expect(data([done("2026-12-11", .day1), session]).dueRoutine(on: today) == .day1)
    }

    @Test("con el entreno de hoy terminado, el siguiente")
    func finishedToday() {
        #expect(data([done("2026-12-11", .day1), done(today, .day2)]).dueRoutine(on: today) == .day3)
    }

    @Test("el entreno de otro día sin terminar no cuenta")
    func unfinished() {
        #expect(data([done("2026-12-09", .day1), makeSession("2026-12-11", routine: .day2)]).dueRoutine(on: today) == .day2)
    }

    @Test("la última vez que se hizo una rutina")
    func lastWorkout() {
        let history = [done("2026-12-11", .day1), done("2026-12-04", .day1), done("2026-12-09", .day2), makeSession(today, routine: .day1)]
        #expect(history.lastWorkout(of: .day1)?.date == "2026-12-11")
        #expect(history.lastWorkout(of: .day2)?.date == "2026-12-09")
        #expect(history.lastWorkout(of: .day3) == nil)
    }
}
