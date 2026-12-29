import Domain
import Presentation

/// Cambiar en el reloj las reps de una serie (#156): tocar su casilla abre el dial; con ✓ se guardan, y con ✕
/// todo queda como estaba. Se ven aquí al momento y se le mandan al iPhone, que es quien las guarda.
extension WatchModel {
    /// El dial abierto, si lo hay.
    public var repsDial: RepsDial? {
        guard let (id, draft) = editedReps, let exercise = workout?.exercises.first(where: { $0.id == id }) else { return nil }
        return RepsDial(exercise: exercise.name, series: WatchText.series(draft.series, of: draft.seriesCount, in: exercise),
                        reps: draft.current, hasPrevious: draft.hasPrevious, hasNext: draft.hasNext)
    }

    /// Tocar una casilla de la tarjeta.
    public func openReps(series: Int, ofExerciseAt index: Int) {
        guard let exercises = workout?.exercises, exercises.indices.contains(index) else { return }
        let exercise = withRepsFromHere(exercises[index])
        guard canChangeReps(of: exercise), let id = exercise.id, let reps = exercise.todayReps,
              let draft = RepsDraft(reps: reps, targetReps: exercise.targetReps, series: series) else { return }
        editedReps = (id, draft)
    }

    /// La corona o el dedo en el dial.
    public func setReps(_ reps: Int) {
        editedReps?.draft.set(reps)
    }

    public func previousSeries() {
        editedReps?.draft.goToPrevious()
    }

    public func nextSeries() {
        editedReps?.draft.goToNext()
    }

    /// ✕: sin cambiar nada.
    public func cancelReps() {
        editedReps = nil
    }

    /// ✓: todas las series cambiadas.
    public func saveReps() {
        guard let (id, draft) = editedReps else { return }
        cancelReps()
        guard let received = receivedReps(of: id) else { return }
        let latest = unconfirmedReps[id]?.reps ?? received
        let reps = draft.applied(to: latest)
        guard reps != latest else { return }
        if unconfirmedReps[id] != nil {
            unconfirmedReps[id]?.change(to: reps, at: clock.now())
        } else {
            unconfirmedReps[id] = UnconfirmedReps(base: received, reps: reps, changedAt: clock.now())
        }
        publishReps(of: id)
        showExercises()
    }

    /// Los saltados no, como sus casillas atenuadas; con un iPhone con la app de antes, tampoco: no lo leería.
    func canChangeReps(of exercise: WatchSnapshot.Exercise) -> Bool {
        exercise.id != nil && exercise.todayReps != nil && !exercise.skipped
    }

    func withRepsFromHere(_ exercise: WatchSnapshot.Exercise) -> WatchSnapshot.Exercise {
        guard let id = exercise.id, let changed = unconfirmedReps[id] else { return exercise }
        return exercise.doing(changed.reps)
    }

    /// Con lo recién llegado del iPhone: lo que ya ha contestado manda él; lo que aún no, se le vuelve a
    /// mandar, por si se perdió.
    func confirmReps() {
        for (id, changed) in unconfirmedReps {
            if let received = receivedReps(of: id), changed.isAwaiting(after: received) {
                publishReps(of: id)
            } else {
                unconfirmedReps[id] = nil
            }
        }
    }

    /// Ya no hay entreno, o es otro.
    func forgetReps() {
        cancelReps()
        workout = nil
        unconfirmedReps = [:]
    }

    private func receivedReps(of id: ExerciseID) -> [Int?]? {
        workout?.exercises.first { $0.id == id }?.todayReps
    }

    private func publishReps(of id: ExerciseID) {
        guard let day = workout?.date, let changed = unconfirmedReps[id] else { return }
        repsPublisher?.publish(changed.change(of: id, on: day))
    }
}
