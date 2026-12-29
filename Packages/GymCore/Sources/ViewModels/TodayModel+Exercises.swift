import Domain
import Presentation

/// Lo elegido en el selector (`ExercisePickerModel`) entra en el entreno: añadido o en el puesto de otro, y
/// el cambio recíproco que se ofrece después de cambiar.
extension TodayModel {
    /// El ejercicio elegido o recién creado entra en el entreno (y para siempre, en la rutina):
    /// añadido al final o en el puesto del que se cambia.
    func place(_ exercise: ExerciseID, for purpose: ExercisePickerModel.Purpose, in data: TrainingData) async {
        switch purpose {
        case .add: await add(exercise, in: data)
        case .swap(let index): await swap(at: index, to: exercise, in: data)
        }
    }

    private func add(_ exercise: ExerciseID, in data: TrainingData) async {
        var data = data
        guard data.addToWorkout(exercise, scope: picker.scope, on: today) else { return }
        await app.update(data)
    }

    // MARK: - Cambiar por otro

    private func swap(at index: Int, to exercise: ExerciseID, in data: TrainingData) async {
        guard let session = activeSession, session.logs.indices.contains(index) else { return }
        let outgoing = session.logs[index].exerciseID
        var data = data
        guard let swapped = data.swapInWorkout(at: index, to: exercise, scope: picker.scope, on: today) else { return }
        openExercise = exercise
        // Dejar para siempre el que ya está no lo cambia.
        if exercise == outgoing { editing.unfocus() } else { editing.replaceLog(at: index) }
        await app.update(data)
        // Para siempre no queda original (`swappedFrom`): el otro día no cambia.
        if swapped.swappedFrom != nil { offerReciprocal(from: session.routineID, new: exercise, outgoing: outgoing) }
    }

    /// Si el ejercicio nuevo es de otra rutina (y solo de una) que aún no se ha hecho esta semana,
    /// se ofrece hacer el cambio inverso allí la próxima vez.
    private func offerReciprocal(from routine: RoutineID, new: ExerciseID, outgoing: ExerciseID) {
        guard let (target, swap) = data.reciprocalSwap(from: routine, new: new, outgoing: outgoing, on: today) else { return }
        let targetName = data.routines.name(of: target)
        reciprocalOffer = ReciprocalOffer(
            routine: target, swap: swap, title: TodayText.reciprocalTitle,
            message: TodayText.reciprocalMessage(new: data.catalog.name(of: new), outgoing: data.catalog.name(of: outgoing), routine: targetName),
            acceptLabel: TodayText.reciprocalAccept(targetName)
        )
    }

    /// Recibe la oferta que se acepta, no la lee de `reciprocalOffer`: SwiftUI cierra la alerta
    /// (`declineReciprocal`) antes de ejecutar la acción del botón.
    public func acceptReciprocal(_ offer: ReciprocalOffer) async {
        reciprocalOffer = nil
        var data = data
        data.pendingSwaps[offer.routine] = offer.swap
        await app.update(data)
        app.notice = TodayText.reciprocalScheduled(data.routines.name(of: offer.routine))
    }

    public func declineReciprocal() {
        reciprocalOffer = nil
    }
}
