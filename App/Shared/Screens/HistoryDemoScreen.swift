/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad del calendario del Historial,
/// para la app y sus tests de interfaz.
enum HistoryDemoScreen: String, CaseIterable, Sendable {
    case history = "historial"
    /// Con el año entero en el calendario.
    case year = "historial-anual"
    /// La última sesión, abierta.
    case session = "sesion"
}

extension AccessibilityID {
    /// `month` o `year`.
    static func calendarSpan(_ span: String) -> String { "calendar-span-\(span)" }
    static let calendarTitle = "calendar-title"
    static let calendarPrevious = "calendar-previous"
    static let calendarNext = "calendar-next"
    static let calendarDayPrefix = "calendar-day-"
    static func calendarDay(_ isoDate: String) -> String { calendarDayPrefix + isoDate }
    /// Un mes en el año, de 1 a 12.
    static func calendarMonth(_ month: Int) -> String { "calendar-month-\(month)" }
}
