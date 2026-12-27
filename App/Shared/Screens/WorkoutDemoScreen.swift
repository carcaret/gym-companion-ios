/// Las pantallas de demo (`-pantalla`) del entreno en curso, para la app y sus tests de interfaz.
enum WorkoutDemoScreen: String, CaseIterable, Sendable {
    case workout = "entreno"
    /// Con el descanso contando.
    case resting = "descansando"
}
