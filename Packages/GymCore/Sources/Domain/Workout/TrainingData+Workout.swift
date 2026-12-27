/// El entreno del día sobre todos los datos: lo que cambia en el historial, la rutina y los
/// cambios pendientes al empezar, añadir, quitar, reordenar y terminar. (`views/hoy.js` de la PWA.)
extension TrainingData {
    /// Los ejercicios con los que empezaría `routine` el día `day` (`startWorkout`): los suyos, con el
    /// cambio pendiente de esa semana ya hecho.
    public func plannedExercises(of routine: RoutineID, on day: LocalDate) -> [ExerciseID] {
        PendingSwap.consume(pendingSwaps[routine], in: routines.routine(routine)?.exerciseIDs ?? [], weekStart: day.weekStart).exerciseIDs
    }

    /// Empieza `routine` el día `day`: consume el cambio pendiente de la semana, planifica cada
    /// ejercicio con su mejor semilla reciente y sustituye el entreno de ese día, si lo había.
    public mutating func startWorkout(routine: RoutineID, on day: LocalDate) {
        let planned = routines.routine(routine)?.exerciseIDs ?? []
        let consumption = PendingSwap.consume(pendingSwaps[routine], in: planned, weekStart: day.weekStart)
        if consumption.clearNow { pendingSwaps[routine] = nil }
        let history = history
        var session = Session.planned(date: day, routine: routine, exerciseIDs: consumption.exerciseIDs) { id, _ in
            history.bestRecentSeed(for: id, today: day)
        }
        // El cambio pendiente es de esta semana: el log recuerda el de la rutina, como al cambiarlo
        // a mano (sin él, reordenar metía el cambiado en la rutina para siempre).
        for (index, original) in planned.enumerated() where session.logs[index].exerciseID != original {
            session.logs[index].swappedFrom = original
        }
        self.history.removeAll { $0.date == day }
        self.history.append(session)
    }

    /// El ejercicio entra al final del entreno y, para siempre, también de la rutina. Sin entreno en
    /// curso ese día no cambia nada y devuelve `false`.
    @discardableResult
    public mutating func addToWorkout(_ exercise: ExerciseID, scope: ExerciseScope, on day: LocalDate) -> Bool {
        guard var session = activeWorkout(on: day) else { return false }
        var log = ExerciseLog(planning: exercise, from: history.bestRecentSeed(for: exercise, today: day))
        log.oneOff = scope == .today
        if scope == .always { editRoutine(session.routineID) { $0.append(exercise) } }
        session.logs.append(log)
        history.replace(session)
        return true
    }

    /// Cambia el ejercicio de la posición `index`. Para siempre, además ocupa el puesto del original
    /// en la rutina, y el que ya está puesto solo por hoy se puede dejar (conserva lo apuntado). Uno
    /// puntual no está en la rutina, así que su cambio es siempre solo de hoy. Devuelve el log que
    /// queda, o `nil` si no se puede cambiar.
    @discardableResult
    public mutating func swapInWorkout(at index: Int, to exercise: ExerciseID, scope: ExerciseScope, on day: LocalDate) -> ExerciseLog? {
        guard var session = activeWorkout(on: day), session.logs.indices.contains(index) else { return nil }
        let current = session.logs[index]
        let isPermanent = scope == .always && !current.oneOff
        if isPermanent, !canEnterRoutine(exercise, replacing: current, in: session.routineID) { return nil }
        if !(isPermanent && exercise == current.exerciseID) {
            let seed = history.bestRecentSeed(for: exercise, today: day)
            guard (try? session.swapExercise(at: index, to: exercise, seed: seed)) != nil else { return nil }
        }
        if isPermanent {
            session.logs[index].swappedFrom = nil
            let original = current.routineExerciseID
            editRoutine(session.routineID) { $0 = $0.map { $0 == original ? exercise : $0 } }
        }
        history.replace(session)
        return session.logs[index]
    }

    /// Lo quita del entreno y, con `alsoFromRoutine`, también de la rutina.
    public mutating func removeFromWorkout(_ exercise: ExerciseID, alsoFromRoutine: Bool, on day: LocalDate) {
        guard var session = activeWorkout(on: day) else { return }
        if alsoFromRoutine { editRoutine(session.routineID) { $0.removeAll { $0 == exercise } } }
        session.logs.removeAll { $0.exerciseID == exercise }
        history.replace(session)
    }

    /// Mueve un ejercicio del entreno. Los logs mandan y la rutina se deriva de ellos: sin los
    /// puntuales y con cada cambio guardado por su ejercicio original. Devuelve si se movió.
    @discardableResult
    public mutating func reorderWorkout(from source: Int, to destination: Int, on day: LocalDate) -> Bool {
        guard var session = activeWorkout(on: day), source != destination, session.logs.indices.contains(source),
              session.logs.indices.contains(destination) else { return false }
        session.logs = session.logs.moving(from: source, to: destination)
        let derived = session.logs.filter { !$0.oneOff }.map(\.routineExerciseID)
        editRoutine(session.routineID) { $0 = derived }
        history.replace(session)
        return true
    }

    /// Da por terminado el entreno del día y borra el cambio pendiente de su rutina. No valida: eso
    /// se mira antes (`Session.validation`).
    public mutating func finishWorkout(on day: LocalDate) {
        guard var session = activeWorkout(on: day) else { return }
        session.finish()
        pendingSwaps[session.routineID] = nil
        history.replace(session)
    }

    /// El entreno sin terminar del día, si lo hay.
    public func activeWorkout(on day: LocalDate) -> Session? {
        history.activeSession(on: day)
    }

    // MARK: - El selector de ejercicios (añadir, cambiar, crear y el cambio recíproco)

    /// Lo que se puede añadir al entreno del día: los del catálogo que no están ni en su rutina ni
    /// en el entreno, por orden alfabético.
    public func addCandidates(on day: LocalDate) -> [Exercise] {
        guard let session = activeWorkout(on: day) else { return [] }
        let excluded = Set(routines.routine(session.routineID)?.exerciseIDs ?? []).union(session.logs.map(\.exerciseID))
        return catalog.all.filter { !excluded.contains($0.id) }.sorted { SpanishCollation.precedes($0.name, $1.name) }
    }

    /// Los ejercicios por los que se puede cambiar el de la posición `index`: los que no están en el
    /// entreno y, para siempre, tampoco en la rutina (salvo el original, para volver a él).
    public func swapCandidates(at index: Int, scope: ExerciseScope, on day: LocalDate) -> SwapCandidates? {
        guard let session = activeWorkout(on: day), session.logs.indices.contains(index) else { return nil }
        let current = session.logs[index]
        let present = Set(session.logs.map(\.exerciseID))
        let candidates = catalog.all.filter {
            !present.contains($0.id) && (scope == .today || canEnterRoutine($0.id, replacing: current, in: session.routineID))
        }
        return catalog.swapCandidates(candidates, replacing: current.exerciseID, routines: routines,
                                      currentRoutine: session.routineID, scope: scope)
    }

    /// El ejercicio de la posición `index` está cambiado solo por hoy y se puede dejar para siempre.
    public func canKeepSwap(at index: Int, on day: LocalDate) -> Bool {
        guard let session = activeWorkout(on: day), session.logs.indices.contains(index) else { return false }
        let current = session.logs[index]
        return current.swappedFrom != nil && !current.oneOff
            && canEnterRoutine(current.exerciseID, replacing: current, in: session.routineID)
    }

    /// `exercise` puede ocupar en la rutina el puesto de `log` sin quedar repetido.
    private func canEnterRoutine(_ exercise: ExerciseID, replacing log: ExerciseLog, in routine: RoutineID) -> Bool {
        exercise == log.routineExerciseID || routines.routine(routine)?.exerciseIDs.contains(exercise) != true
    }

    /// Queda algún ejercicio del catálogo fuera del entreno del día (para «Cambiar por otro»).
    public func hasSwapCandidates(on day: LocalDate) -> Bool {
        guard let session = activeWorkout(on: day) else { return false }
        let present = Set(session.logs.map(\.exerciseID))
        return catalog.ids.contains { !present.contains($0) }
    }

    /// Un ejercicio nuevo en el catálogo, con el id que sale de su nombre. Si ya hay uno con ese id,
    /// no cambia nada y devuelve `nil`.
    public mutating func createExercise(named name: String, group: MuscleGroup?) -> ExerciseID? {
        guard !catalog.hasExercise(named: name) else { return nil }
        let id = ExerciseID(ExerciseID.slug(from: name))
        catalog = Catalog(catalog.all + [Exercise(id: id, name: name, group: group)])
        return id
    }

    /// Tras cambiar en `routine` `outgoing` por `new`: si `new` es de otra rutina (y solo de una)
    /// que aún no se ha hecho esta semana, el cambio inverso que haría allí la próxima vez.
    public func reciprocalSwap(from routine: RoutineID, new: ExerciseID, outgoing: ExerciseID,
                               on day: LocalDate) -> (routine: RoutineID, swap: PendingSwap)? {
        guard let target = routines.reciprocalSwapTarget(from: routine, for: new),
              !history.hasCompletedSession(of: target, inWeekStarting: day.weekStart),
              let swap = PendingSwap.make(from: new, to: outgoing, targetRoutine: routines.routine(target)?.exerciseIDs ?? [],
                                          weekStart: day.weekStart)
        else { return nil }
        return (target, swap)
    }

    private mutating func editRoutine(_ id: RoutineID, _ change: (inout [ExerciseID]) -> Void) {
        guard let index = routines.firstIndex(where: { $0.id == id }) else { return }
        change(&routines[index].exerciseIDs)
    }
}
