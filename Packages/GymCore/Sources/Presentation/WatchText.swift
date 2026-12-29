import Domain

/// Los textos del reloj.
public enum WatchText {
    public static let waiting = "Abre Gym en el iPhone"
    public static let noWorkout = "Empieza el entreno en el iPhone"
    public static let firstTime = "Primera vez"
    public static let skipped = "Saltado"
    public static let start = "Empezar"
    /// El título de la lista de rutinas.
    public static let routines = "Gym"
    public static let startFailed = "No se ha podido empezar a medir. Mira los permisos de Salud en el iPhone."
    public static let last = "Última"
    public static let total = "total"
    public static let restIdle = "toca para descansar"
    public static let resting = "Descanso"
    public static let restOverdue = "A por la siguiente"
    // Las fichas de la página de «Terminar».
    public static let activeEnergy = "kcal activas"
    public static let totalEnergy = "totales"
    public static let finish = "Terminar"
    /// La pregunta que confirma «Terminar» (decisión del usuario, 2026-10-31).
    public static let finishTitle = "¿Terminar el entreno?"
    /// En esa pregunta, no terminar.
    public static let keepTraining = "Seguir"
    public static let finished = "Entreno terminado"
    /// Lo que dice VoiceOver que hace tocar el resumen.
    public static let closeSummaryHint = "Cierra el resumen"
    /// Lo que dice VoiceOver delante del tiempo pequeño del descanso.
    public static let workoutTime = "Tiempo del entreno"
    /// Sin medida aún (el pulso).
    public static let noMeasure = "—"
    public static let bodyweight = "Peso corporal"

    /// "62,5 kg", o "Peso corporal" sin peso.
    public static func weight(_ weight: Double) -> String {
        weight > 0 ? LogText.weight(weight) : bodyweight
    }

    /// Lo que va junto al peso: "11·11·10·8", las reps de hoy (`plannedReps`).
    public static func planReps(_ exercise: WatchSnapshot.Exercise) -> String {
        LogText.reps(plannedReps(exercise))
    }

    /// Las mismas, una por casilla: "11", "11", "10", "8".
    public static func seriesReps(_ exercise: WatchSnapshot.Exercise) -> [String] {
        plannedReps(exercise).map { LogText.reps([$0]) }
    }

    /// Las reps de hoy de cada serie (`nil`, sin rellenar), que arrancan con las que tocan. Con un iPhone con
    /// la app de antes, que no las manda, las de la mejor sesión reciente si es del peso de hoy y, si no, las
    /// objetivo (decisión del usuario, 2026-10-31).
    public static func plannedReps(_ exercise: WatchSnapshot.Exercise) -> [Int?] {
        exercise.todayReps ?? exercise.bestAtTodayWeight?.reps ?? Array(repeating: exercise.targetReps, count: exercise.series)
    }

    /// "60 kg · 10·10·8": el ejercicio en una línea, en la lista y descansando.
    public static func summary(_ exercise: WatchSnapshot.Exercise) -> String {
        "\(weight(exercise.weight)) · \(planReps(exercise))"
    }

    /// "2/6": la posición `index` (desde 0) de `count`.
    public static func position(_ index: Int, of count: Int) -> String {
        "\(index + 1)/\(count)"
    }

    /// "7 ejercicios".
    public static func exerciseCount(_ count: Int) -> String {
        Plural.exercises(count)
    }

    /// "Te toca · 7 ejercicios": la rutina que toca, en la lista.
    public static func due(exercises count: Int) -> String {
        "Te toca · \(exerciseCount(count))"
    }

    /// "Hace 5 días": cuándo se hizo una rutina, siempre en días (`DateText.relative` pasa a semanas
    /// y, después de un mes, no dice nada).
    public static func lastDone(_ date: LocalDate?, today: LocalDate) -> String {
        guard let days = date?.days(until: today) else { return "Nunca hecha" }
        return switch days {
        case ...0: "Hoy"
        case 1: "Ayer"
        default: "Hace \(days) días"
        }
    }

    /// "23:41", y pasada la hora, "63:23": el tiempo del entreno o del descanso, siempre en minutos
    /// y segundos (decisión del usuario, 2026-10-31; antes, "1:03:23").
    public static func duration(_ duration: Duration) -> String {
        let total = max(0, Int(duration.components.seconds))
        return "\(total / 60):\(twoDigits(total % 60))"
    }

    /// Lo que dice el descanso según en qué punto está.
    public static func restLabel(_ state: RestTimer.State) -> String {
        switch state {
        case .idle: restIdle
        case .resting: resting
        case .overdue: restOverdue
        }
    }

    /// Lo que dice VoiceOver que hace tocar el tiempo.
    public static func restHint(_ state: RestTimer.State) -> String {
        switch state {
        case .idle: "Empieza el descanso"
        case .resting, .overdue: "Termina el descanso"
        }
    }

    // Lo que lee VoiceOver en la tarjeta, que junta sus partes en una frase.

    /// "Ejercicio 3 de 7", donde se ve "3/7".
    public static func spokenPosition(_ index: Int, of count: Int) -> String {
        "Ejercicio \(index + 1) de \(count)"
    }

    /// "10, 10 y 8 repeticiones", donde se ven las casillas.
    public static func spokenReps(_ reps: [Int?]) -> String {
        guard let last = reps.last else { return "" }
        let spoken = reps.map { $0.map(String.init) ?? "sin rellenar" }
        let unit = reps.count == 1 && last == 1 ? "repetición" : "repeticiones"
        let list = reps.count == 1 ? spoken[0] : "\(spoken.dropLast().joined(separator: ", ")) y \(spoken[reps.count - 1])"
        return "\(list) \(unit)"
    }

    // Cambiar las reps de una serie (#156).

    /// "Serie 2 de 4 · antes 10", con las de la vez anterior si es del peso de hoy.
    public static func series(_ index: Int, of count: Int, in exercise: WatchSnapshot.Exercise) -> String {
        let position = "Serie \(index + 1) de \(count)"
        guard let previous = exercise.previousAtTodayWeight?.reps, previous.indices.contains(index), let reps = previous[index] else { return position }
        return "\(position) · antes \(reps)"
    }

    /// "Serie 2, 10 repeticiones": lo que dice VoiceOver de una casilla.
    public static func spokenSeries(_ index: Int, reps: Int?) -> String {
        "Serie \(index + 1), \(spokenReps([reps]))"
    }

    public static let changeRepsHint = "Cambia las repeticiones"
    public static let reps = "Repeticiones"
    public static let saveReps = "Guardar"
    public static let previousSeries = "Serie anterior"
    public static let nextSeries = "Serie siguiente"

    /// Lo que hace tocar la tarjeta del ejercicio, y una fila de la lista.
    public static let openExercisesHint = "Abre la lista de ejercicios"
    public static let pickExerciseHint = "Pasa a este ejercicio"

    /// "128", o "—" sin medida aún.
    public static func heartRate(_ beatsPerMinute: Double?) -> String {
        beatsPerMinute.map { "\(Int($0.rounded()))" } ?? noMeasure
    }

    /// "172".
    public static func energy(_ kilocalories: Double) -> String {
        "\(Int(kilocalories.rounded()))"
    }

    /// "412 kcal · 118 ppm": las activas y el pulso medio del entreno; sin ninguna medida del pulso, solo
    /// las kcal.
    public static func measured(_ summary: WorkoutSummary) -> String {
        ["\(energy(summary.activeEnergy)) kcal", summary.averageHeartRate.map { "\(heartRate($0)) ppm" }]
            .compactMap(\.self).joined(separator: " · ")
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
