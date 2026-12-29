import Domain
import Presentation
import Testing

// Portados de tests/unit/stats.test.js de la PWA (formatSpan, buildExercisePhrase y la frase de
// buildExerciseRows) y de los nombres de grupo de views/estadisticas.js.

@Suite("formatSpan")
struct SpanTests {
    @Test("menos de dos semanas, en días")
    func days() { #expect(ProgressText.span(days: 9) == "9 días") }

    @Test("menos de dos meses, en semanas")
    func weeks() { #expect(ProgressText.span(days: 21) == "3 semanas") }

    @Test("a partir de dos meses, en meses")
    func months() { #expect(ProgressText.span(days: 120) == "4 meses") }
}

@Suite("buildExercisePhrase")
struct PhraseTests {
    @Test("sin recorrido dice cuántas sesiones lleva")
    func noTrack() {
        #expect(ProgressText.phrase(ExerciseProgress(status: .noTrack, sessionCount: 2)) == "2 sesiones, aún sin recorrido")
    }

    @Test("progreso por peso")
    func weight() {
        #expect(ProgressText.phrase(ExerciseProgress(status: .progressing, weightFrom: 220, weightTo: 240, spanDays: 21)) == "220 → 240 kg en 3 semanas")
    }

    @Test("progreso por reps al mismo peso")
    func reps() {
        #expect(ProgressText.phrase(ExerciseProgress(status: .progressing, weightFrom: 68, weightTo: 68, repsFrom: 38, repsTo: 41)) == "38 → 41 reps al mismo peso")
    }

    @Test("estancado sin fallar reps")
    func stalledAllHit() {
        #expect(ProgressText.phrase(ExerciseProgress(status: .stalled, sessionsWithoutRecord: 5, bestReps: 27, allHit: true)) == "6 sesiones idénticas, ninguna rep fallada")
    }

    // «estancado con fallos usa el tiempo» de la PWA: ahora cuenta sesiones, porque tras un parón
    // «2 meses sin superar» eran dos sesiones (decisión del usuario, 2026-11-02;
    // docs/pwa-tests-no-aplican.tsv).
    @Test("estancado con fallos cuenta las sesiones que no superan el récord")
    func stalledMissed() {
        #expect(ProgressText.phrase(ExerciseProgress(status: .stalled, sessionsWithoutRecord: 4, bestReps: 40, allHit: false)) == "4 sesiones sin superar 40 reps")
        #expect(ProgressText.phrase(ExerciseProgress(status: .stalled, sessionsWithoutRecord: 1, bestReps: 44, allHit: false)) == "1 sesión sin superar 44 reps")
    }
}

// Lo que no llega al umbral del estancado sale como «progresa» (decisión del usuario, 2026-11-27,
// opción (a) de #112).
@Suite("La frase de lo que no llega al umbral")
struct BelowThresholdPhraseTests {
    @Test("cuenta lo avanzado hasta el récord")
    func reps() {
        let progress = ExerciseProgress(status: .progressing, sessionsWithoutRecord: 2, weightFrom: 18, weightTo: 18, repsFrom: 33, repsTo: 35, bestReps: 35)
        #expect(ProgressText.phrase(progress) == "33 → 35 reps al mismo peso")
    }

    @Test("si el récord es la primera sesión de la ventana, las sesiones sin superarlo")
    func recordFirst() {
        let progress = ExerciseProgress(status: .progressing, sessionsWithoutRecord: 2, weightFrom: 18, weightTo: 18, repsFrom: 35, repsTo: 35, bestReps: 35)
        #expect(ProgressText.phrase(progress) == "2 sesiones sin superar 35 reps")
    }
}

@Suite("Lo que se ve al abrir un ejercicio")
struct ProgressDetailTextTests {
    @Test("las series desde el récord: la 1.ª y la última")
    func setsChange() {
        #expect(ProgressText.setsChange(SetsChange(firstFrom: 11, firstTo: 12, lastFrom: 8, lastTo: 6)) == "1.ª serie 11 → 12 · última 8 → 6")
    }
}

@Suite("buildExerciseRows")
struct RowPhraseTests {
    @Test("cada fila trae su frase")
    func phrase() {
        let data = TrainingData(
            catalog: Catalog([Exercise(id: "a", name: "Aaa")]),
            history: ["2026-06-05", "2026-06-12", "2026-06-19"].map {
                Session(date: LocalDate($0), routineID: "DIA1", completed: true,
                        logs: [ExerciseLog(exerciseID: "a", series: 3, targetReps: 10, actualReps: [10], weight: 10)])
            }
        )
        let row = data.progressRows(for: ["a"], anchor: "2026-06-19", weeks: 8)[0]
        #expect(!ProgressText.phrase(row).isEmpty)
    }
}

@Suite("Nombres de grupo")
struct GroupNameTests {
    // «Sin grupo», sin los paréntesis de la PWA (cambiado con la aprobación del usuario,
    // 2026-10-27).
    @Test("con su ortografía, y «Sin grupo» sin paréntesis")
    func names() {
        #expect(GroupText.name(.biceps) == "Bíceps")
        #expect(GroupText.name(.triceps) == "Tríceps")
        #expect(GroupText.name(.pecho) == "Pecho")
        #expect(GroupText.name(.cuadriceps) == "Cuádriceps")
        #expect(GroupText.name(.femoralGluteo) == "Femoral y glúteo")
        #expect(GroupText.name(.gemelos) == "Gemelos")
        #expect(GroupText.name("brazos") == "Brazos")
        #expect(GroupText.name(nil) == "Sin grupo")
    }
}

@Suite("Textos de Progreso")
struct ProgressScreenTextTests {
    /// En iOS, cada etiqueta suelta empieza en mayúscula (repaso de la HIG, 2026-10-28; la PWA las
    /// ponía en minúscula).
    @Test("las leyendas empiezan en mayúscula")
    func legends() {
        #expect(ProgressText.direct == "Directo")
        #expect(ProgressText.indirect == "Indirecto")
        #expect(ProgressText.window(weeks: 8) == "Últimas 8 semanas")
    }
}

@Suite("Textos de las filas de Progreso")
struct ProgressRowTextTests {
    @Test("las series por semana, con un decimal como mucho")
    func perWeek() {
        #expect(ProgressText.perWeek(12.75) == "12,8")
        #expect(ProgressText.perWeek(11) == "11")
        #expect(ProgressText.perWeek(2.5) == "2,5")
        #expect(ProgressText.perWeek(1.25) == "1,3")
        #expect(ProgressText.setsPerWeek(12.56) == "12,6 series por semana")
        #expect(ProgressText.setsPerWeek(1) == "1 serie por semana")
    }

    @Test("una semana de un grupo, para VoiceOver")
    func spokenWeek() {
        #expect(ProgressText.spokenWeek(WeekSets(start: "2026-12-23", sets: 13.5)) == "Semana del 23 de diciembre, 13,5 series")
        #expect(ProgressText.spokenWeek(WeekSets(start: "2026-12-23", sets: 1)) == "Semana del 23 de diciembre, 1 serie")
    }

    @Test("el peso de la fila no repite el de la frase")
    func weight() {
        let weightUp = ExerciseProgress(weight: 15, status: .progressing, weightFrom: 14, weightTo: 15, spanDays: 21)
        #expect(ProgressText.phrase(weightUp) == "14 → 15 kg en 3 semanas")
        #expect(ProgressText.weight(weightUp) == nil)
        #expect(ProgressText.weight(ExerciseProgress(weight: 68, status: .progressing, weightFrom: 68, weightTo: 68)) == "68 kg")
        #expect(ProgressText.weight(ExerciseProgress(weight: 30, status: .stalled, weightFrom: 25, weightTo: 30)) == "30 kg")
        #expect(ProgressText.weight(ExerciseProgress(weight: 0, status: .stalled)) == nil)
    }
}

/// El dibujo del cuerpo y lo que lo acompaña (#137).
@Suite("Textos del cuerpo de Progreso")
struct ProgressBodyTextTests {
    /// Las series de cada grupo, en una sola sesión y sin trabajo indirecto.
    private func groups(_ series: [(MuscleGroup?, Int)]) -> [GroupSets] {
        let exercises = series.enumerated().map { index, item in
            Exercise(id: ExerciseID("e\(index)"), name: "E\(index)", group: item.0, secondaryGroups: [])
        }
        let logs = zip(exercises, series).map { ExerciseLog(exerciseID: $0.id, series: $1.1, targetReps: 10, actualReps: [], weight: 10) }
        let data = TrainingData(catalog: Catalog(exercises), routines: [],
                                history: [Session(date: "2026-06-19", routineID: "DIA1", completed: true, logs: logs)])
        return data.groupSets(anchor: "2026-06-19")
    }

    @Test("VoiceOver dice el grupo con más trabajo y el que menos")
    func summary() {
        #expect(ProgressText.bodySummary(groups([(.triceps, 40), (.espalda, 112), (.pecho, 80)]), weeks: 8)
            == "Más trabajo: espalda, 14 series por semana. Menos: tríceps, 5")
        #expect(ProgressText.bodySummary(groups([(.femoralGluteo, 100), (.biceps, 8)]), weeks: 8)
            == "Más trabajo: femoral y glúteo, 12,5 series por semana. Menos: bíceps, 1")
    }

    @Test("de un mes, que no son semanas enteras")
    func month() {
        #expect(ProgressText.bodySummary(groups([(.espalda, 62), (.triceps, 31)]), weeks: 31.0 / 7)
            == "Más trabajo: espalda, 14 series por semana. Menos: tríceps, 7")
    }

    @Test("con un solo grupo no hay menos; los que no tienen grupo, o uno que no se pinta, no cuentan")
    func fewGroups() {
        #expect(ProgressText.bodySummary(groups([(nil, 200), ("otro", 100), (.pecho, 8)]), weeks: 8) == "Más trabajo: pecho, 1 serie por semana")
        #expect(ProgressText.bodySummary(groups([(nil, 200)]), weeks: 8) == nil)
        #expect(ProgressText.bodySummary([], weeks: 8) == nil)
    }

    @Test("los ejercicios sin grupo se avisan, y dónde se les pone")
    func withoutGroup() {
        #expect(ProgressText.withoutGroup(1) == "1 ejercicio sin grupo no sale en el dibujo. Se le pone en el catálogo, dentro de Todos los ejercicios.")
        #expect(ProgressText.withoutGroup(2) == "2 ejercicios sin grupo no salen en el dibujo. Se les pone en el catálogo, dentro de Todos los ejercicios.")
    }
}

@Suite("Textos de Todos los ejercicios")
struct AllExercisesTextTests {
    @Test("la última vez de uno antiguo, con su año")
    func lastTime() {
        #expect(ProgressText.lastTime("2026-03-05") == "Última vez, 5 mar 2026")
    }

    @Test("una fila en una frase, para VoiceOver")
    func spoken() {
        let log = ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: [10, 10, 8], weight: 60)
        #expect(ProgressText.spokenExercise("Press Banca", log: log, lastTime: nil) == "Press Banca, 60 kilos, 10, 10, 8")
        #expect(ProgressText.spokenExercise("Press Banca", log: log, lastTime: "Última vez, 5 mar 2026")
            == "Press Banca, 60 kilos, 10, 10, 8, Última vez, 5 mar 2026")
    }
}
