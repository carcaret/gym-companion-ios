/// El entreno en curso de un vistazo, sin abrir la app (la pantalla de bloqueo y la Dynamic Island, #142):
/// el ejercicio abierto en el iPhone y cuándo empezaron el entreno y el descanso.
public struct WorkoutGlance: Hashable, Sendable {
    /// Desde cuándo cuenta cada tiempo. No son cuentas atrás: el tiempo lo pinta el sistema, sin la app.
    public struct Times: Codable, Hashable, Sendable {
        /// Cuándo empezó el entreno; `nil` si no se sabe (lo empezó otro iPhone).
        public let workoutStartedAt: Moment?
        /// Cuándo empezó el descanso; `nil`, no hay.
        public let restStartedAt: Moment?

        public init(workoutStartedAt: Moment?, restStartedAt: Moment?) {
            self.workoutStartedAt = workoutStartedAt
            self.restStartedAt = restStartedAt
        }
    }

    public struct Exercise: Hashable, Sendable {
        public let name: String
        public let log: ExerciseLog

        public init(name: String, log: ExerciseLog) {
            self.name = name
            self.log = log
        }
    }

    public let date: LocalDate
    public let routineName: String
    /// La rutina y todas, en su orden: de ahí sale su color.
    public let routineID: RoutineID
    public let routineOrder: [RoutineID]
    /// El abierto; `nil` con todos cerrados.
    public let exercise: Exercise?
    public let times: Times

    public init(date: LocalDate, routineName: String, routineID: RoutineID, routineOrder: [RoutineID], exercise: Exercise?, times: Times) {
        self.date = date
        self.routineName = routineName
        self.routineID = routineID
        self.routineOrder = routineOrder
        self.exercise = exercise
        self.times = times
    }
}

extension TrainingData {
    /// El de `today`, con el ejercicio `openExercise`; `nil` sin entreno en curso ese día.
    public func workoutGlance(on today: LocalDate, openExercise: ExerciseID?, times: WorkoutGlance.Times) -> WorkoutGlance? {
        guard let session = activeWorkout(on: today) else { return nil }
        return WorkoutGlance(
            date: session.date, routineName: routines.name(of: session.routineID), routineID: session.routineID,
            routineOrder: routines.map(\.id),
            exercise: openExercise.flatMap(session.log).map { WorkoutGlance.Exercise(name: catalog.name(of: $0.exerciseID), log: $0) },
            times: times
        )
    }
}
