import Domain

/// Puerto: desde el reloj, decir al iPhone en qué ejercicio se está, para la pantalla de bloqueo (en
/// Apple, WatchConnectivity). Si no está a tiro se pierde, y va otra vez con el siguiente descanso.
public protocol ExercisePublisher: Sendable {
    func publish(_ exercise: ExerciseOnWatch)
}

/// El ejercicio en el que se está en el reloj y el día del entreno.
public struct ExerciseOnWatch: Hashable, Sendable {
    public let exercise: ExerciseID
    public let day: LocalDate

    public init(exercise: ExerciseID, day: LocalDate) {
        self.exercise = exercise
        self.day = day
    }
}
