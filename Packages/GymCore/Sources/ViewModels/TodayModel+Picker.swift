import Domain
import Presentation

/// El selector de ejercicios del entreno en curso: añadir, cambiar por otro, crear uno nuevo y el
/// cambio recíproco que se ofrece después de cambiar.
extension TodayModel {
    public var picker: Picker? {
        guard let purpose = pickerPurpose, let session = activeSession else { return nil }
        switch purpose {
        case .add: return addPicker(session)
        case .swap(let index): return swapPicker(session, at: index)
        }
    }

    private func addPicker(_ session: Session) -> Picker {
        makePicker(.add, title: TodayText.addTitle(data.routines.name(of: session.routineID)),
                   sections: [section(nil, data.addCandidates(on: today), showsGroup: true, in: session)])
    }

    private func swapPicker(_ session: Session, at index: Int) -> Picker? {
        guard let candidates = data.swapCandidates(at: index, scope: pickerScope, on: today) else { return nil }
        let replaced = session.logs[index]
        // Sin grupo propio no hay "mismo grupo": una sola sección, sin título.
        let sections = candidates.group.map { group in
            [section(GroupText.name(group), candidates.sameGroup, showsGroup: false, in: session),
             section(TodayText.otherGroupsSection, candidates.others, showsGroup: true, in: session)]
        } ?? [section(nil, candidates.others, showsGroup: true, in: session)]
        let name = data.catalog.name(of: replaced.exerciseID)
        let canKeep = pickerScope == .always && pickerTyped.isEmpty && data.canKeepSwap(at: index, on: today)
        return makePicker(.swap(index: index), title: TodayText.swapTitle, subtitle: TodayText.swapSubtitle(name),
                          sections: sections, offersScope: !replaced.oneOff,
                          keptSwap: canKeep ? KeptSwap(exercise: replaced.exerciseID, label: TodayText.keepSwap(name)) : nil)
    }

    /// Lo común a añadir y cambiar: también se puede crear uno nuevo, con lo buscado o en su pantalla.
    private func makePicker(_ purpose: PickerPurpose, title: String, subtitle: String? = nil, sections: [PickerSection?],
                            offersScope: Bool = true, keptSwap: KeptSwap? = nil) -> Picker {
        let typed = pickerTyped
        let isNew = !typed.isEmpty && !data.catalog.hasExercise(named: typed)
        return Picker(purpose: purpose, title: title, subtitle: subtitle, sections: sections.compactMap(\.self),
                      offersScope: offersScope, keptSwap: keptSwap,
                      searchCreateLabel: isNew ? TodayText.createNamed(typed) : nil, offersNewExercise: typed.isEmpty)
    }

    private var pickerTyped: String { pickerQuery.trimmingWhitespace() }

    /// Los de `exercises` que casan con lo buscado; `nil` si no queda ninguno.
    private func section(_ title: String?, _ exercises: [Exercise], showsGroup: Bool, in session: Session) -> PickerSection? {
        let needle = pickerTyped.searchFolded
        let matching = needle.isEmpty ? exercises : exercises.filter { $0.name.searchFolded.contains(needle) }
        let rows = matching.map { exercise in
            let routines = data.routines.others(than: session.routineID, containing: exercise.id).map(\.name)
            return PickerRow(exercise: exercise, detail: TodayText.pickerDetail(group: showsGroup ? GroupText.name(exercise.group) : nil,
                                                                                routines: routines))
        }
        return rows.isEmpty ? nil : PickerSection(title: title, rows: rows)
    }

    /// "+ Ejercicio".
    public func openAddPicker() {
        guard activeSession != nil else { return }
        openPicker(.add, scope: .always)
    }

    /// Hay algún ejercicio del catálogo fuera del entreno: si no, «Cambiar por otro» no se ofrece.
    public var canSwap: Bool { data.hasSwapCandidates(on: today) }

    /// "Cambiar por otro".
    public func openSwapPicker(at index: Int) {
        guard canSwap, let session = activeSession, session.logs.indices.contains(index) else { return }
        openPicker(.swap(index: index), scope: .today)
    }

    /// Con lo habitual elegido: lo que se añade se queda en la rutina y lo que se cambia, no.
    private func openPicker(_ purpose: PickerPurpose, scope: ExerciseScope) {
        pickerPurpose = purpose
        pickerQuery = ""
        pickerScope = scope
    }

    public func closePicker() {
        pickerPurpose = nil
    }

    public func choose(_ exercise: ExerciseID) async {
        await commitTyping()
        guard let purpose = pickerPurpose else { return }
        pickerPurpose = nil
        await put(exercise, for: purpose, in: data)
    }

    /// El ejercicio elegido o recién creado entra en el entreno (y para siempre, en la rutina):
    /// añadido al final o en el puesto del que se cambia.
    private func put(_ exercise: ExerciseID, for purpose: PickerPurpose, in data: TrainingData) async {
        switch purpose {
        case .add: await add(exercise, in: data)
        case .swap(let index): await swap(at: index, to: exercise, in: data)
        }
    }

    private func add(_ exercise: ExerciseID, in data: TrainingData) async {
        var data = data
        guard data.addToWorkout(exercise, scope: pickerScope, on: today) else { return }
        await app.update(data)
    }

    // MARK: - Crear

    /// El nombre escrito en la pantalla de crear deja crear (la ✓ encendida).
    public var canCreateExercise: Bool { !createName.trimmingWhitespace().isEmpty }

    /// "Crear nuevo ejercicio" desde el selector, sin nada buscado: su pantalla, vacía y sin mensaje
    /// de error (repaso de la HIG, 2026-10-28; antes, una alerta con un campo).
    public func openCreate() {
        createName = ""
        createGroup = nil
        createMessage = nil
        isCreatePresented = true
    }

    /// "Crear «Press Arnold»": lo buscado, de un toque.
    public func createFromSearch() async {
        guard picker?.searchCreateLabel != nil else { return }
        createName = pickerTyped
        createGroup = nil
        await createExercise()
    }

    /// "Crear": entra como uno elegido, añadido o cambiado, solo hoy o siempre. Si ya existe, la
    /// pantalla sigue abierta con el nombre y lo dice.
    public func createExercise() async {
        let name = createName.trimmingWhitespace()
        guard !name.isEmpty else {
            isCreatePresented = false
            return
        }
        guard let purpose = pickerPurpose else { return }
        var data = data
        guard let id = data.createExercise(named: name, group: createGroup) else {
            createMessage = TodayText.alreadyExists
            isCreatePresented = true
            return
        }
        createMessage = nil
        isCreatePresented = false
        pickerPurpose = nil
        createName = ""
        createGroup = nil
        await put(id, for: purpose, in: data)
    }

    // MARK: - Cambiar por otro

    private func swap(at index: Int, to exercise: ExerciseID, in data: TrainingData) async {
        guard let session = activeSession, session.logs.indices.contains(index) else { return }
        let outgoing = session.logs[index].exerciseID
        var data = data
        guard let swapped = data.swapInWorkout(at: index, to: exercise, scope: pickerScope, on: today) else { return }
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
