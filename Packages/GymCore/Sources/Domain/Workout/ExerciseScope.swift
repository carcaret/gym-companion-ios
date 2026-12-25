/// Hasta cuándo vale añadir o cambiar un ejercicio en el entreno en curso.
public enum ExerciseScope: CaseIterable, Hashable, Sendable {
    /// Solo en el entreno de hoy: la rutina no cambia.
    case today
    /// También en la rutina, para las próximas veces.
    case always
}
