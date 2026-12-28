import Domain
import Testing

/// Lo que falta para el objetivo, según la sesión de la que sale el plan (#131).
@Suite("Lo que falta para el objetivo")
struct PlanTargetTests {
    private let today: LocalDate = "2026-12-14"

    private func done(_ date: LocalDate, _ log: ExerciseLog) -> Session {
        makeSession(date, completed: true, logs: [log])
    }

    @Test("las reps que faltan, serie a serie; pasarse en una no compensa otra")
    func missing() {
        #expect(makeLog(expected: 10, actual: [10, 9, 8]).repsToTarget == 3)
        #expect(makeLog(expected: 10, actual: [12, 9, 10]).repsToTarget == 1)
    }

    @Test("con todas las series en el objetivo, 0: toca subir")
    func met() {
        #expect(makeLog(expected: 10, actual: [10, 11, 10]).repsToTarget == 0)
    }

    @Test("saltado o sin reps, nada que decir")
    func nothing() {
        #expect(makeLog(expected: 10, actual: [8, 8, 8], skipped: true).repsToTarget == nil)
        #expect(makeLog(expected: 10).repsToTarget == nil)
        #expect(makeLog(expected: 10, actual: []).repsToTarget == nil)
    }

    @Test("con alguna serie sin reps, lo que falta en las demás; si llegan, no se da por cumplido")
    func partial() {
        #expect(makeLog(expected: 10, actual: [10, 8, nil]).repsToTarget == 2)
        #expect(makeLog(expected: 10, actual: [10, 10, nil]).repsToTarget == nil)
    }

    @Test("sin ninguna sesión previa, nada")
    func noHistory() {
        #expect([Session]().repsToTarget(for: "press_banca", today: today) == nil)
        // La de hoy es la que se planifica.
        #expect([done(today, makeLog(actual: [8, 8, 8]))].repsToTarget(for: "press_banca", today: today) == nil)
    }

    @Test("cuenta la mejor sesión reciente, no la última")
    func bestSession() {
        let history = [
            done("2026-12-07", makeLog(weight: 60, expected: 10, actual: [10, 9, 9])),
            done("2026-12-11", makeLog(weight: 55, expected: 10, actual: [10, 10, 10])),
        ]
        #expect(history.repsToTarget(for: "press_banca", today: today) == 2)
        #expect(history.planSession(for: "press_banca", today: today)?.date == "2026-12-07")
    }

    @Test("si después se fue a por más reps con ese peso, falta para ese objetivo, y el entreno arranca con él")
    func raisedTarget() {
        let history = [
            done("2026-12-02", makeLog(weight: 5, expected: 9, actual: [9, 9, 9, 9])),
            done("2026-12-09", makeLog(weight: 5, expected: 10, actual: [10, 9, 8, 8])),
        ]
        #expect(history.planSession(for: "press_banca", today: today)?.date == "2026-12-02")
        #expect(history.repsToTarget(for: "press_banca", today: today) == 4)
        let seed = history.bestRecentSeed(for: "press_banca", today: today)
        #expect(seed.targetReps == 10)
        #expect(seed.actualReps == [9, 9, 9, 9])
    }

    @Test("un objetivo de después no cuenta si es menor, con otro peso o de una sesión saltada")
    func unrelatedTarget() {
        let best = done("2026-12-02", makeLog(weight: 60, expected: 9, actual: [9, 9, 9]))
        for later in [
            makeLog(weight: 60, expected: 8, actual: [8, 8, 8]),
            makeLog(weight: 55, expected: 12, actual: [12, 10, 10]),
            makeLog(weight: 60, expected: 12, actual: [12, 12, 12], skipped: true),
        ] {
            #expect([best, done("2026-12-09", later)].repsToTarget(for: "press_banca", today: today) == 0)
        }
    }

    @Test("un ejercicio sin sesiones recientes, la última que se hizo: de ella sale también el plan")
    func dormant() {
        let history = [
            done("2026-06-01", makeLog(weight: 70, expected: 10, actual: [10, 10, 10])),
            done("2026-06-08", makeLog(weight: 60, expected: 10, actual: [10, 10, 6])),
            done("2026-12-11", makeLog(weight: 60, expected: 10, actual: [10, 10, 10], skipped: true)),
        ]
        #expect(history.repsToTarget(for: "press_banca", today: today) == 4)
        #expect(history.planSession(for: "press_banca", today: today)?.date == "2026-06-08")
        #expect(history.bestRecentSeed(for: "press_banca", today: today).weight == 60)
    }
}
