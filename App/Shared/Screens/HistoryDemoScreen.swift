/// Las pantallas de demo (`-pantalla`) del Historial, para la app y sus tests de interfaz.
enum HistoryDemoScreen: String, CaseIterable, Sendable {
    case history = "historial"
    /// Con el año entero en el calendario.
    case year = "historial-anual"
    /// La última sesión, abierta.
    case session = "sesion"
}
