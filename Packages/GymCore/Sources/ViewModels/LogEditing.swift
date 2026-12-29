import Domain

/// Lo que se está editando en una lista de tarjetas de ejercicio (el entreno en curso y el editor
/// del Historial): la serie enfocada, lo tecleado que aún no se ha aplicado y los errores que marcó
/// la última validación, por posición.
struct LogEditing {
    /// La serie enfocada, sobre la que actúa el − / +; sin ninguna, actúa sobre el peso.
    private(set) var focusedSeries: (log: Int, series: Int)?
    /// Lo tecleado en un campo que aún no se ha aplicado (`TypedValue`).
    private(set) var typed: TypedValue?
    /// La nota tecleada que aún no se ha guardado, con su ejercicio.
    private(set) var typedNote: (exercise: ExerciseID, text: String)?
    private(set) var validationErrors: [Int: [LogValidationError]] = [:]

    /// La serie enfocada del log `index`, si la hay.
    func focusedSeries(at index: Int) -> Int? {
        focusedSeries?.log == index ? focusedSeries?.series : nil
    }

    /// Tocar una serie la enfoca; tocarla otra vez vuelve al peso.
    mutating func focus(_ series: Int, at index: Int) {
        if let focused = focusedSeries, focused.log == index, focused.series == series {
            focusedSeries = nil
        } else {
            focusedSeries = (index, series)
        }
    }

    mutating func unfocus() {
        focusedSeries = nil
    }

    /// Cerrar la tarjeta `index` quita el foco de sus series.
    mutating func unfocus(at index: Int) {
        if focusedSeries?.log == index { focusedSeries = nil }
    }

    mutating func type(_ parameter: LogParameter, text: String, at index: Int) {
        typed = TypedValue(parameter: parameter, text: text, index: index)
    }

    /// Lo tecleado pendiente, que deja de estarlo.
    mutating func takeTyped() -> TypedValue? {
        defer { typed = nil }
        return typed
    }

    mutating func typeNote(_ text: String, of exercise: ExerciseID) {
        typedNote = (exercise, text)
    }

    mutating func takeTypedNote() -> (exercise: ExerciseID, text: String)? {
        defer { typedNote = nil }
        return typedNote
    }

    // MARK: - Los cambios que mueven el foco

    /// Un paso del − / +. Si se lleva la serie por delante, el foco pasa a la que queda en su sitio.
    mutating func step(_ parameter: LogParameter, direction: Int, of log: inout ExerciseLog, at index: Int) {
        let before = log.series
        log.step(parameter, direction: direction)
        if case .reps(let series) = parameter, log.series != before { removed(series, leaving: log.series, at: index) }
    }

    /// Duplicar una serie enfoca la nueva, justo detrás.
    mutating func duplicateSeries(_ series: Int, of log: inout ExerciseLog, at index: Int) {
        let before = log.series
        log.duplicateSeries(at: series)
        guard log.series != before else { return }
        focusedSeries = (index, series + 1)
        moveErrors(at: index) { $0 > series ? $0 + 1 : $0 }
    }

    /// Quitar una serie enfoca la que queda en su sitio.
    mutating func removeSeries(_ series: Int, of log: inout ExerciseLog, at index: Int) {
        let before = log.series
        log.removeSeries(at: series)
        if log.series != before { removed(series, leaving: log.series, at: index) }
    }

    private mutating func removed(_ series: Int, leaving count: Int, at index: Int) {
        focusedSeries = (index, min(series, count - 1))
        moveErrors(at: index) { $0 == series ? nil : $0 > series ? $0 - 1 : $0 }
    }

    /// Lo marcado al validar sigue en su serie, aunque cambie de sitio, hasta que se vuelve a validar.
    private mutating func moveErrors(at index: Int, _ position: (Int) -> Int?) {
        validationErrors[index] = validationErrors[index]?.compactMap { $0.moved(to: position) }
    }

    // MARK: - Validar

    /// Marca los errores de `logs` y devuelve el primero que los tiene; sin ninguno, `nil`.
    mutating func validate(_ logs: [ExerciseLog]) -> Int? {
        validationErrors = logs.validation.errorsByLog
        return validationErrors.keys.min()
    }

    mutating func clearErrors(at index: Int) {
        validationErrors[index] = nil
    }

    mutating func clearErrors() {
        validationErrors = [:]
    }

    // MARK: - Los cambios que mueven las tarjetas

    /// Al arrastrar una tarjeta, lo marcado va con su ejercicio.
    mutating func moveLog(from source: Int, to destination: Int) {
        let last = max(source, destination, validationErrors.keys.max() ?? 0)
        arrangeLogs(Array(0...last).moving(from: source, to: destination))
    }

    /// El ejercicio de `index` se cambia por otro, que no tiene nada marcado.
    mutating func replaceLog(at index: Int) {
        unfocus()
        clearErrors(at: index)
    }

    /// Los ejercicios cambian de puesto o se quitan: `order` dice, de cada puesto, cuál ocupaba antes el
    /// que queda en él.
    mutating func arrangeLogs(_ order: [Int]) {
        unfocus()
        let before = validationErrors
        validationErrors = [:]
        for (index, old) in order.enumerated() { validationErrors[index] = before[old] }
    }

    mutating func reset() {
        self = LogEditing()
    }
}
