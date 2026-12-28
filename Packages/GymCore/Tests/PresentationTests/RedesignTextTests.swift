import Domain
import Presentation
import Testing

/// Los textos nuevos del rediseño (#131).
@Suite("Textos de Entrenar")
struct TodayRedesignTextTests {
    @Test("la cabecera del día")
    func header() {
        #expect(TodayText.dueToday == "Te toca hoy")
        #expect(TodayText.lastDone("2026-12-14") == "Último, el 14/12")
        #expect(TodayText.contents(exercises: 7, series: 25) == "7 ejercicios · 25 series")
        #expect(TodayText.contents(exercises: 1, series: 1) == "1 ejercicio · 1 serie")
        #expect(TodayText.contents(exercises: 0, series: 0) == "Sin ejercicios")
    }

    @Test("lo que falta para el objetivo")
    func target() {
        #expect(TodayText.targetTag(repsToTarget: 3) == "+3 reps")
        #expect(TodayText.targetTag(repsToTarget: 1) == "+1 rep")
        #expect(TodayText.targetTag(repsToTarget: 0) == "Sube")
    }

    @Test("un ejercicio de la lista, en una frase para VoiceOver")
    func spoken() {
        func log(_ reps: [Int?], weight: Double = 60) -> ExerciseLog {
            ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: reps, weight: weight)
        }
        #expect(TodayText.spokenExercise("Press", log: log([10, 10, 8]), repsToTarget: 2) == "Press, 60 kilos, 10, 10, 8, faltan 2 repeticiones")
        #expect(TodayText.spokenExercise("Press", log: log([10, 10, 9], weight: 62.5), repsToTarget: 1)
            == "Press, 62,5 kilos, 10, 10, 9, falta 1 repetición")
        #expect(TodayText.spokenExercise("Fondos", log: log([10, 10, 10], weight: 0), repsToTarget: 0)
            == "Fondos, 10, 10, 10, objetivo cumplido, toca subir")
        #expect(TodayText.spokenExercise("Press", log: log([10], weight: 1), repsToTarget: nil) == "Press, 1 kilo, 10, sin completar, sin completar")
        #expect(TodayText.spokenExercise("Remo", log: log([], weight: 0), repsToTarget: nil) == "Remo, 3 series sin completar")
    }

    @Test("debajo de cada serie, lo de la última vez")
    func previousReps() {
        let previous = ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: [10, 9], weight: 50)
        #expect(TodayText.previousReps(at: 1, in: previous) == "antes 9")
        #expect(TodayText.previousReps(at: 2, in: previous) == "antes —")
        #expect(TodayText.previousReps(at: 3, in: previous) == "nueva")
        #expect(TodayText.previousReps(at: 0, in: nil) == "nueva")
    }

    @Test("cuántas series fueron la última vez, solo si no son las mismas")
    func previousSeries() {
        #expect(TodayText.previousSeries(4, current: 3) == "Antes, 4 series")
        #expect(TodayText.previousSeries(1, current: 2) == "Antes, 1 serie")
        #expect(TodayText.previousSeries(3, current: 3) == nil)
    }

    @Test("el menú de una serie, contando desde 1")
    func menu() {
        #expect(TodayText.duplicateSeries(1) == "Duplicar serie 2")
        #expect(TodayText.removeSeries(1) == "Quitar serie 2")
    }
}

@Suite("Textos del calendario y los récords")
struct HistoryRedesignTextTests {
    @Test("los dos primeros ejercicios y cuántos más")
    func names() {
        #expect(HistoryText.shortSummary(["Press", "Curl", "Remo", "Fondos", "Prensa"]) == "Press, Curl y 3 más")
        #expect(HistoryText.shortSummary(["Press", "Curl", "Remo"]) == "Press, Curl y 1 más")
        #expect(HistoryText.shortSummary(["Press", "Curl"]) == "Press, Curl")
        #expect(HistoryText.shortSummary(["Press"]) == "Press")
        #expect(HistoryText.shortSummary([]) == "Sin ejercicios")
    }

    @Test("los récords de una sesión; sin ninguno, nada")
    func records() {
        #expect(HistoryText.records(2) == "2 récords")
        #expect(HistoryText.records(1) == "1 récord")
        #expect(HistoryText.records(0) == nil)
    }

    @Test("las semanas seguidas y los entrenos del año, con su número o solo la etiqueta")
    func counters() {
        #expect(HistoryText.weekStreak(12) == "12 semanas seguidas")
        #expect(HistoryText.weekStreak(1) == "1 semana seguida")
        #expect(HistoryText.weekStreak(0) == "0 semanas seguidas")
        #expect(HistoryText.weekStreakLabel(1) == "semana seguida")
        #expect(HistoryText.workouts(98, inYear: 2026) == "98 entrenos en 2026")
        #expect(HistoryText.workouts(1, inYear: 2026) == "1 entreno en 2026")
        #expect(HistoryText.workoutsLabel(98, inYear: 2026) == "entrenos en 2026")
    }

    @Test("lo que dice VoiceOver de un día y de un mes del calendario")
    func calendar() {
        #expect(HistoryText.trainedDay("2026-12-14", routine: "Día 1") == "14 de diciembre, Día 1")
        #expect(HistoryText.month(YearMonth(of: "2026-12-01"), workouts: 10) == "Diciembre, 10 entrenos")
        #expect(HistoryText.month(YearMonth(of: "2026-08-01"), workouts: 1) == "Agosto, 1 entreno")
    }

    @Test("la fecha de una sesión y, hasta un mes, cuánto hace")
    func detailSubtitle() {
        #expect(HistoryText.detailSubtitle("2026-12-14", today: "2026-12-17") == "lun, 14 dic 2026 · Hace 3 días")
        #expect(HistoryText.detailSubtitle("2026-06-20", today: "2026-12-17") == "sáb, 20 jun 2026")
    }
}
