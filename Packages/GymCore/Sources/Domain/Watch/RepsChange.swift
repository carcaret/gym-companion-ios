/// Las reps cambiadas en el reloj, lo que viaja al iPhone (#156): de un ejercicio, cuántas tiene ahora cada
/// serie que se ha tocado. Es el valor y no la diferencia, así que aplicarlo dos veces no estropea nada.
public struct RepsChange: Hashable, Sendable {
    public let exercise: ExerciseID
    /// El día del entreno.
    public let day: LocalDate
    /// Por el puesto de la serie, desde 0.
    public let reps: [Int: Int]
    /// Cuándo se cambiaron: uno anterior al último que ha llegado ya no cuenta.
    public let changedAt: Moment

    public init(exercise: ExerciseID, day: LocalDate, reps: [Int: Int], changedAt: Moment) {
        self.exercise = exercise
        self.day = day
        self.reps = reps
        self.changedAt = changedAt
    }
}

extension TrainingData {
    /// Las reps cambiadas en el reloj, como tecleadas aquí (`ExerciseLog.setRep`). También con el entreno ya
    /// terminado: pueden llegar después de la petición de terminarlo. Las series y los ejercicios que ya no
    /// están se ignoran.
    public mutating func changeReps(_ change: RepsChange) {
        guard var session = history.session(on: change.day),
              let index = session.logs.firstIndex(where: { $0.exerciseID == change.exercise }) else { return }
        for (series, reps) in change.reps where session.logs[index].seriesReps.indices.contains(series) {
            session.logs[index].setRep(at: series, to: reps)
        }
        history.replace(session)
    }
}
