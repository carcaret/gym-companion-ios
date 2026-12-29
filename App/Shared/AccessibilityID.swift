/// Los identificadores de accesibilidad que buscan los tests de interfaz. Los comparten la app y
/// `UITests` (`project.yml`): cambiar uno aquí cambia los dos lados, y un nombre que ya no existe no
/// compila.
enum AccessibilityID {
    // El reloj
    static let watchStart = "watch-start"
    static let watchRest = "watch-rest"
    static let watchHeartRate = "watch-heart-rate"
    static let watchWorkoutTime = "watch-workout-time"
    static let watchExercises = "watch-exercises"
    static let watchFinish = "watch-finish"
    static let watchConfirmFinish = "watch-confirm-finish"
    static let watchKeepTraining = "watch-keep-training"
    static let watchDone = "watch-done"
    static func watchRoutine(_ id: String) -> String { "watch-routine-\(id)" }
    /// Una casilla de la tarjeta del reloj.
    static func watchSeries(_ series: Int, exercise: Int) -> String { "watch-series-\(exercise)-\(series)" }
    static let watchRepsDial = "watch-reps-dial"
    static let watchNextSeries = "watch-next-series"
    static let watchSaveReps = "watch-save-reps"
    /// Una fila de la lista de ejercicios, por su posición.
    static func watchExerciseRow(_ index: Int) -> String { "watch-exercise-row-\(index)" }

    // Rutinas y entreno
    static let startWorkout = "start-workout"
    static let finishWorkout = "finish-workout"
    /// «Ver ficha», en la tarjeta abierta.
    static let openExercise = "open-exercise"
    static let addExercise = "add-exercise"
    static let createExercise = "create-exercise"
    static let createFromSearch = "create-from-search"
    static let keepSwap = "keep-swap"
    static let createName = "create-name"
    static let createConfirm = "create-confirm"
    static func routine(_ id: String) -> String { "routine-\(id)" }

    // La tarjeta de un ejercicio
    static let cardPrefix = "card-"
    static func card(_ exercise: String) -> String { cardPrefix + exercise }
    static func series(_ index: Int) -> String { "series-\(index)" }
    static func stripBar(_ index: Int) -> String { "strip-bar-\(index)" }

    /// Peso, series y objetivo, y cada parte de su fila: `weight-plus`, `series-field`…
    enum Parameter: String, CaseIterable {
        case weight, series
    }

    enum ParameterPart: String {
        case minus, field, plus, value
    }

    static func parameter(_ parameter: Parameter, _ part: ParameterPart) -> String { "\(parameter.rawValue)-\(part.rawValue)" }

    // Historial
    static let historyPrefix = "history-"
    static func history(_ isoDate: String) -> String { historyPrefix + isoDate }
    static let sessionEdit = "session-edit"
    static let sessionDone = "session-done"
    static let sessionCancel = "session-cancel"

    // Progreso y catálogo
    static let statsExercises = "stats-exercises"
    static func statsRow(_ exercise: String) -> String { "stats-row-\(exercise)" }
    static let statsGroupPrefix = "stats-group-"
    static func statsGroup(_ name: String) -> String { statsGroupPrefix + name }
    static let catalogButton = "catalog-button"

    /// El título de la cabecera de una pantalla (`DayHeader`); la barra no lo enseña.
    static let headerTitle = "header-title"

    // Sincronización y ajustes
    static let syncIndicator = "sync-indicator"
    static let notice = "notice"
    static let settingsRepository = "settings-repository"
    static let settingsBranch = "settings-branch"
    static let settingsPath = "settings-path"
    static let settingsToken = "settings-token"
    static let settingsClose = "settings-close"
    static let settingsVersion = "settings-version"
    static let dataRetry = "data-retry"
    static let dataDownload = "data-download"
}
