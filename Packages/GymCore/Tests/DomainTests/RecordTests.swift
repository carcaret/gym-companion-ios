import Domain
import Testing

/// El récord de una sesión y la mejor marca (#131): más peso que nunca, o más reps totales que nunca
/// con el peso más alto.
@Suite("Récords y mejor marca")
struct RecordTests {
    private func done(_ date: LocalDate, _ logs: ExerciseLog...) -> Session {
        makeSession(date, completed: true, logs: logs)
    }

    private func press(_ weight: Double, _ reps: [Int?], skipped: Bool = false) -> ExerciseLog {
        makeLog("press", weight: weight, series: reps.count, actual: reps, skipped: skipped)
    }

    private func kinds(_ history: [Session]) -> [RecordKind] { history.exerciseRecords().map(\.kind) }

    @Test("la primera vez no cuenta")
    func first() {
        #expect(kinds([done("2026-12-01", press(50, [10, 10]))]).isEmpty)
        #expect(press(50, [10]).record(beating: nil) == nil)
    }

    @Test("más peso que nunca, aunque sean menos reps")
    func weight() {
        let history = [done("2026-12-01", press(50, [10, 10])), done("2026-12-04", press(52.5, [6, 6]))]
        #expect(history.exerciseRecords() == [ExerciseRecord(date: "2026-12-04", exerciseID: "press", kind: .weight)])
    }

    @Test("más reps totales que nunca con el peso más alto")
    func reps() {
        let history = [done("2026-12-01", press(50, [10, 10])), done("2026-12-04", press(50, [11, 10]))]
        #expect(history.exerciseRecords() == [ExerciseRecord(date: "2026-12-04", exerciseID: "press", kind: .reps)])
    }

    @Test("más reps con menos peso no es récord")
    func lighter() {
        #expect(kinds([
            done("2026-12-01", press(50, [10, 10])), done("2026-12-04", press(60, [8, 8])), done("2026-12-08", press(50, [15, 15])),
        ]) == [.weight])
    }

    @Test("empatar no es récord")
    func tie() {
        #expect(kinds([done("2026-12-01", press(50, [10, 10])), done("2026-12-04", press(50, [11, 9]))]).isEmpty)
    }

    @Test("lo saltado, lo que no tiene reps y lo que está en curso ni es récord ni cuenta para los siguientes")
    func ignored() {
        #expect(kinds([
            done("2026-12-01", press(50, [10, 10])),
            done("2026-12-02", press(80, [10, 10], skipped: true)),
            done("2026-12-03", press(80, [nil, nil])),
            makeSession("2026-12-04", completed: false, logs: [press(80, [10, 10])]),
            done("2026-12-05", press(50, [11, 10])),
        ]) == [.reps])
    }

    @Test("sin peso cuentan las reps; pasar de sin peso a con peso es más peso")
    func bodyweight() {
        #expect(kinds([
            done("2026-12-01", press(0, [10, 10])), done("2026-12-04", press(0, [11, 10])), done("2026-12-08", press(5, [6, 6])),
        ]) == [.reps, .weight])
    }

    @Test("cada ejercicio con lo suyo, por fechas aunque el historial venga desordenado")
    func several() {
        let history = [
            done("2026-12-08", press(55, [8, 8]), makeLog("curl", weight: 12, series: 1, actual: [12])),
            done("2026-12-01", press(50, [10, 10]), makeLog("curl", weight: 12, series: 1, actual: [10])),
            done("2026-12-04", press(50, [12, 10])),
        ]
        #expect(history.exerciseRecords() == [
            ExerciseRecord(date: "2026-12-04", exerciseID: "press", kind: .reps),
            ExerciseRecord(date: "2026-12-08", exerciseID: "press", kind: .weight),
            ExerciseRecord(date: "2026-12-08", exerciseID: "curl", kind: .reps),
        ])
    }

    @Test("la mejor marca: el peso más alto y las mejores reps con él, la primera vez que se hicieron")
    func best() throws {
        let history = [
            done("2026-12-01", press(60, [8, 7])), done("2026-12-04", press(60, [8, 8])), done("2026-12-08", press(60, [9, 7])),
            done("2026-12-11", press(50, [15, 15])),
        ]
        let best = try #require(history.personalBest(of: "press"))
        #expect(best.weight == 60)
        #expect(best.totalReps == 16)
        #expect(best.session.date == "2026-12-04")
        #expect(history.personalBest(of: "curl") == nil)
    }

    @Test("la mejor marca antes de un día no cuenta la de ese día")
    func bestBefore() {
        let history = [done("2026-12-01", press(50, [10, 10])), done("2026-12-04", press(60, [8, 8]))]
        #expect(history.personalBest(of: "press", before: "2026-12-04")?.weight == 50)
        #expect(history.personalBest(of: "press", before: "2026-12-01") == nil)
        #expect(press(55, [8, 8]).record(beating: history.personalBest(of: "press", before: "2026-12-04")) == .weight)
    }
}
