extension TrainingData {
    /// La rutina que toca el día `day`: la del entreno en curso o, si no hay, la siguiente a la del
    /// último entreno hecho, en el orden de las rutinas y volviendo a empezar tras la última. Sin
    /// historial, la primera.
    ///
    /// Las rutinas sin ejercicios se saltan, salvo que lo estén todas (la app recién instalada: se
    /// empieza vacía y se añaden ejercicios). Un entreno de una rutina que ya no existe no dice por
    /// dónde iba la rotación, así que cuenta el anterior. `nil` si no hay rutinas.
    public func dueRoutine(on day: LocalDate) -> RoutineID? {
        if let active = history.activeSession(on: day) { return active.routineID }
        let ids = routines.map(\.id)
        let last = history.filter { $0.completed && $0.date <= day && ids.contains($0.routineID) }.max { $0.date < $1.date }
        let start = last.flatMap { ids.firstIndex(of: $0.routineID) }.map { $0 + 1 } ?? 0
        let rotation = routines.indices.map { routines[(start + $0) % routines.count] }
        return (rotation.first { !$0.exerciseIDs.isEmpty } ?? rotation.first)?.id
    }
}

extension Collection where Element == Session {
    /// El último entreno terminado de esa rutina.
    public func lastWorkout(of routine: RoutineID) -> Session? {
        filter { $0.completed && $0.routineID == routine }.max { $0.date < $1.date }
    }
}
