/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad del resumen del mes, para la app y sus
/// tests de interfaz.
enum MonthDemoScreen: String, CaseIterable, Sendable {
    /// El que toca hoy (`TrainingData.summaryMonth`).
    case month = "mes"
    /// Uno entero, con de todo: el de hoy cambia según el día en que se saque la captura.
    case full = "mes-lleno"
    /// El primero, con un solo entreno: nada con lo que comparar ni mejoras.
    case sparse = "mes-casi-vacio"
}

extension AccessibilityID {
    static let monthSummary = "month-summary"
    static let monthPrevious = "month-previous"
    static let monthNext = "month-next"
    static let monthBody = "month-body"
    static func monthIncrease(_ exercise: String) -> String { "month-increase-\(exercise)" }
}
