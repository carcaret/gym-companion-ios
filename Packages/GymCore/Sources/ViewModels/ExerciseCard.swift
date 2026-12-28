import Domain
import Presentation

/// Una tarjeta de ejercicio ya calculada, la misma en Hoy (vista previa y entreno) y en el detalle
/// del Historial (`buildExerciseCardBodyHtml` de la PWA): título y resumen, la nota, el peso, una casilla
/// por serie y la tira de últimas sesiones.
public struct ExerciseCard: Hashable, Sendable, Identifiable {
    public enum SeriesState: Hashable, Sendable {
        /// Llegó al objetivo.
        case done
        /// Rellenada por debajo del objetivo.
        case filled
        case empty
    }

    public struct SeriesCell: Hashable, Sendable {
        public let text: String
        public let value: Int?
        /// "antes 9", o "nueva" si la última vez no se hizo.
        public let previous: String
        public let state: SeriesState
        public let isFocused: Bool
        public let hasError: Bool
    }

    public var id: ExerciseID { exerciseID }
    public let exerciseID: ExerciseID
    public let title: String
    public let subtitle: String
    public let isOpen: Bool
    /// Sin edición (vista previa) todo es de solo lectura: sin − / + ni campos.
    public let isEditable: Bool
    public let weight: Double
    public var series: Int { cells.count }
    public let targetReps: Int
    public let cells: [SeriesCell]
    public let strip: HistoryStripContent?
    public let isSkipped: Bool
    public let isOneOff: Bool
    public let skipLabel: String
    public let removeLabel: String
    /// Errores de validación que hay que marcar.
    public let errors: [LogValidationError]
    /// En el editor del Historial: hay cambios sin guardar (el resumen sale en dorado).
    public let isDirty: Bool

    /// Bate la mejor marca de antes: una sola insignia (decisión del usuario, 2026-12-27).
    public let hasRecord: Bool
    public let group: MuscleGroup?
    /// El color del día de su sesión; sin sesión (la vista previa), ninguno.
    public let day: RoutineTint?
    /// Su ficha, con el color de la rutina de su sesión («Ver ficha»).
    public let route: AppRoute
    /// La nota fija del ejercicio (`Exercise.note`).
    public let note: String?
    /// Sobre lo que actúa el − / +: el peso, o la serie elegida.
    public let selected: LogParameter
    /// Queda más de una serie.
    public let canRemoveSeries: Bool
    /// "Antes, 4 series", si la última vez no fueron las mismas.
    public let previousSeries: String?

    /// Con lo que empieza `subtitle`, si hay peso: "60 kg".
    public var summaryWeight: String? { weight > 0 ? LogText.weight(weight) : nil }
    /// El peso en grande, sin la unidad.
    public var weightText: String { LogText.kilograms(weight) }
    public var hasWeightError: Bool { errors.contains(.negativeWeight) }

    /// `anchor`: el día de la sesión (la tira la pone la última, y ni el récord ni «antes 9» la cuentan).
    init(log: ExerciseLog, data: TrainingData, isOpen: Bool, isEditable: Bool, anchor: LocalDate,
         focusedSeries: Int?, errors: [LogValidationError], showsRecords: Bool, isDirty: Bool = false) {
        exerciseID = log.exerciseID
        title = data.catalog.name(of: log.exerciseID)
        subtitle = LogText.summary(log)
        self.isOpen = isOpen
        self.isEditable = isEditable
        weight = log.weight
        targetReps = log.targetReps
        let previous = data.history.previousSession(of: log.exerciseID, before: anchor)?.log
        let focused = focusedSeries.flatMap { log.seriesReps.indices.contains($0) ? $0 : nil }
        selected = focused.map { .reps(series: $0) } ?? .weight
        cells = log.seriesReps.enumerated().map { series, value in
            let state: SeriesState = value.map { RepOutcome(reps: $0, target: log.targetReps).meetsTarget ? .done : .filled } ?? .empty
            return SeriesCell(text: value.map(String.init) ?? LogText.emptyRep, value: value,
                              previous: TodayText.previousReps(at: series, in: previous), state: state,
                              isFocused: focused == series, hasError: errors.contains { $0.repIndex == series })
        }
        canRemoveSeries = log.canRemoveSeries
        previousSeries = previous.flatMap { TodayText.previousSeries($0.series, current: log.series) }
        strip = HistoryStrip.make(history: data.history, exercise: log.exerciseID, current: log, anchor: anchor)
        hasRecord = showsRecords && log.record(beating: data.history.personalBest(of: log.exerciseID, before: anchor)) != nil
        let exercise = data.catalog[log.exerciseID]
        group = exercise?.group
        note = exercise?.note
        let routine = data.history.session(on: anchor)?.routineID
        day = routine.flatMap { RoutineTint.of($0, in: data.routines.map(\.id)) }
        route = .exercise(log.exerciseID, from: routine)
        isSkipped = log.skipped
        isOneOff = log.oneOff
        skipLabel = TodayText.skipLabel(skipped: log.skipped)
        removeLabel = TodayText.removeLabel(oneOff: log.oneOff)
        self.errors = errors
        self.isDirty = isDirty
    }
}
