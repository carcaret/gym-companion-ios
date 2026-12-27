/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad del resumen del mes, para la app y sus
/// tests de interfaz.
enum MonthDemoScreen: String, CaseIterable, Sendable {
    /// El que toca hoy (`TrainingData.summaryMonth`).
    case month = "mes"
}

extension AccessibilityID {
    static let monthSummary = "month-summary"
}
