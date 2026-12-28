import Domain
import Presentation
import Testing

/// Los textos del resumen del mes (#139).
@Suite("Textos del resumen del mes")
struct MonthSummaryTextTests {
    /// Los entrenos de noviembre y de diciembre, visto el 31 o, con diciembre en curso, el 20.
    private func comparison(november: Int, december: Int, inProgress: Bool = false) -> String {
        func done(_ count: Int, from first: LocalDate) -> [Session] {
            (0..<count).map { Session(date: first.adding(days: $0), routineID: "DIA1", completed: true, logs: []) }
        }
        let data = TrainingData(history: done(1, from: "2026-10-01") + done(november, from: "2026-11-01") + done(december, from: "2026-12-01"))
        return MonthSummaryText.workouts(data.monthSummary(YearMonth(of: "2026-12-01"), today: inProgress ? "2026-12-20" : "2026-12-31"))
    }

    @Test("los entrenos y la diferencia con el mes anterior")
    func workouts() {
        #expect(comparison(november: 11, december: 13) == "13 entrenos, 2 más que en noviembre")
        #expect(comparison(november: 11, december: 10) == "10 entrenos, 1 menos que en noviembre")
        #expect(comparison(november: 1, december: 1) == "1 entreno, igual que en noviembre")
        #expect(comparison(november: 0, december: 3) == "3 entrenos, 3 más que en noviembre")
    }

    // Con el mes a medias se compara con el mismo tramo, y lo dice: si no, no cuadraría con el Historial.
    @Test("con el mes en curso, a estas alturas del anterior")
    func inProgress() {
        #expect(comparison(november: 5, december: 7, inProgress: true) == "7 entrenos, 2 más que a estas alturas de noviembre")
        #expect(comparison(november: 5, december: 5, inProgress: true) == "5 entrenos, igual que a estas alturas de noviembre")
    }

    @Test("sin entrenos no se compara; el primer mes, tampoco")
    func withoutComparison() {
        #expect(comparison(november: 5, december: 0) == "Sin entrenos")
        let first = TrainingData(history: [Session(date: "2026-12-02", routineID: "DIA1", completed: true, logs: [])])
        #expect(MonthSummaryText.workouts(first.monthSummary(YearMonth(of: "2026-12-01"), today: "2026-12-31")) == "1 entreno")
    }

    @Test("una subida de peso, escrita y para VoiceOver")
    func increase() {
        let increase = WeightIncrease(exerciseID: "press", from: 57.5, to: 60)
        #expect(MonthSummaryText.increase(increase) == "57,5 → 60 kg")
        #expect(MonthSummaryText.spokenIncrease(increase, name: "Press Banca") == "Press Banca, de 57,5 a 60 kilos")
        #expect(MonthSummaryText.spokenIncrease(WeightIncrease(exerciseID: "press", from: 0, to: 1), name: "Fondos") == "Fondos, de 0 a 1 kilo")
    }

    @Test("los récords de reps y la racha, enteros o solo la etiqueta")
    func figures() {
        #expect(MonthSummaryText.repRecords(3) == "3 récords de reps")
        #expect(MonthSummaryText.repRecords(1) == "1 récord de reps")
        #expect(MonthSummaryText.repRecordsLabel(1) == "récord de reps")
        #expect(MonthSummaryText.weekStreak(12, inProgress: true) == "12 semanas seguidas")
        #expect(MonthSummaryText.weekStreak(1, inProgress: false) == "1 semana seguida al acabar el mes")
        #expect(MonthSummaryText.weekStreakLabel(12, inProgress: false) == "semanas seguidas al acabar el mes")
    }

    @Test("la tarjeta: lo mejor del mes, sin lo que no hay")
    func card() {
        #expect(MonthSummaryText.card(YearMonth(of: "2026-12-01")) == "Tu diciembre")
        #expect(MonthSummaryText.highlights(increases: 5, repRecords: 3) == "5 subidas de peso y 3 récords de reps")
        #expect(MonthSummaryText.highlights(increases: 1, repRecords: 0) == "1 subida de peso")
        #expect(MonthSummaryText.highlights(increases: 0, repRecords: 1) == "1 récord de reps")
        #expect(MonthSummaryText.highlights(increases: 0, repRecords: 0) == nil)
    }
}
