import Application
import Domain
import Presentation

/// El entreno en curso, terminarlo y quitar ejercicios.
extension TodayModel {
    // MARK: - Entrar y salir

    public var hasActiveWorkout: Bool { activeSession != nil }

    /// Si se ve el entreno en curso, encima de Entrenar.
    public var isWorkoutPresented: Bool { hasActiveWorkout && !hasLeftWorkout }

    /// Volver a Entrenar sin terminar nada (la flecha de iOS o deslizar). Lo tecleado lo aplica su
    /// campo al desaparecer.
    public func leaveWorkout() {
        guard hasActiveWorkout else { return }
        hasLeftWorkout = true
    }

    /// «Seguir con el entreno».
    public func resumeWorkout() {
        hasLeftWorkout = false
    }

    // MARK: - La cabecera del entreno

    /// «Día 1», su color, cuántos ejercicios y si ya hay un récord. `nil` sin entreno en curso.
    public var workoutHeader: WorkoutHeader? {
        guard let session = activeSession else { return nil }
        return WorkoutHeader(title: data.routines.shortName(of: session.routineID),
                             day: data.routines.tint(of: session.routineID),
                             exercises: session.logs.count, hasRecord: hasRecord)
    }

    /// Lo que lleva el entreno. `nil` si se abrió la app con él ya empezado y nadie ha dicho cuándo
    /// (`recoverStart`): el `db.json` no guarda la hora.
    public var elapsed: Duration? {
        guard hasActiveWorkout, let workoutStart else { return nil }
        return uptime() - workoutStart
    }

    /// El entreno ya estaba empezado al abrir la app, y se sabe desde hace cuánto.
    public func recoverStart(elapsed: Duration) {
        guard hasActiveWorkout, workoutStart == nil, elapsed >= .zero else { return }
        workoutStart = uptime() - elapsed
    }

    // MARK: - Entreno en curso

    public var activeCards: [ExerciseCard] {
        guard let session = activeSession else { return [] }
        return session.logs.enumerated().map { index, log in
            card(for: log, index: index, isOpen: log.exerciseID == openExercise, editable: true, anchor: session.date)
        }
    }

    /// La insignia de récord del título.
    public var hasRecord: Bool { activeCards.contains(where: \.hasRecord) }

    /// Acordeón: abrir una cierra las demás; tocar la abierta la cierra.
    public func toggleCard(_ exercise: ExerciseID) {
        openExercise = openExercise == exercise ? nil : exercise
    }

    /// En cuál se está en el reloj. No abre ninguna tarjeta: solo cambia la pantalla de bloqueo. El reloj lo
    /// repite con cada descanso, y repetido no quita el que se haya abierto aquí después.
    func followWatch(_ exercise: ExerciseOnWatch) {
        guard exercise != exerciseOnWatch else { return }
        exerciseOnWatch = exercise
        isWatchFollowed = true
    }

    /// El ejercicio en el que se está, para la pantalla de bloqueo: el último elegido, aquí (la tarjeta
    /// abierta) o en el reloj (decisión del usuario, 2026-12-28).
    var exerciseInProgress: ExerciseID? {
        guard let session = activeSession, isWatchFollowed, let onWatch = exerciseOnWatch, onWatch.day == session.date,
              session.log(of: onWatch.exercise) != nil else { return openExercise }
        return onWatch.exercise
    }

    /// El − / + (`direction` = −1 o 1). En el peso, el escalón depende de la carga; bajar una serie a 0 la
    /// quita.
    public func adjust(_ parameter: LogParameter, direction: Int, at index: Int) async {
        await editLog(at: index) { editing.step(parameter, direction: direction, of: &$0, at: index) }
    }

    /// Valor tecleado en el peso o en una serie.
    public func set(_ parameter: LogParameter, text: String, at index: Int) async {
        await editLog(at: index) { $0.set(parameter, text: text) }
    }

    /// Lo que se va tecleando en un campo: se aplica al salir de él o antes de la siguiente acción.
    public func type(_ parameter: LogParameter, text: String, at index: Int) {
        editing.type(parameter, text: text, at: index)
    }

    /// Aplica lo tecleado pendiente, si lo hay.
    public func commitTyping() async {
        if let note = editing.takeTypedNote() { await setNote(note.text, of: note.exercise) }
        guard let typed = editing.takeTyped() else { return }
        await set(typed.parameter, text: typed.text, at: typed.index)
    }

    /// Lo que se va tecleando en la nota fija: se guarda como lo demás (`commitTyping`).
    public func typeNote(_ text: String, at index: Int) {
        guard let logs = activeSession?.logs, logs.indices.contains(index) else { return }
        editing.typeNote(text, of: logs[index].exerciseID)
    }

    /// La nota es del ejercicio, no del entreno: sale siempre que toque hacerlo.
    private func setNote(_ text: String, of exercise: ExerciseID) async {
        var data = data
        data.catalog.setNote(text, of: exercise)
        guard data != self.data else { return }
        await app.update(data)
    }

    /// Tocar una serie la enfoca, y el − / + actúa sobre ella; tocarla otra vez vuelve al peso.
    public func focusSeries(_ series: Int, at index: Int) {
        editing.focus(series, at: index)
    }

    /// «Duplicar serie 2»: la nueva va detrás, con sus reps, y queda enfocada.
    public func duplicateSeries(_ series: Int, at index: Int) async {
        await editLog(at: index) { editing.duplicateSeries(series, of: &$0, at: index) }
    }

    /// «Quitar serie 2». La única que queda no se quita.
    public func removeSeries(_ series: Int, at index: Int) async {
        await editLog(at: index) { editing.removeSeries(series, of: &$0, at: index) }
    }

    public func toggleSkip(at index: Int) async {
        await editLog(at: index) { $0.toggleSkip() }
    }

    /// Arrastrar una tarjeta (la rutina sigue al entreno: `reorderWorkout`).
    public func reorder(from source: Int, to destination: Int) async {
        await commitTyping()
        var data = data
        guard data.reorderWorkout(from: source, to: destination, on: today) else { return }
        editing.moveLog(from: source, to: destination)
        await app.update(data)
    }

    /// Lo que da `onMove` de SwiftUI: la posición antes de la que se suelta (una más allá de la
    /// final, si se mueve hacia abajo).
    public func moveCard(from source: Int, toOffset offset: Int) async {
        await reorder(from: source, to: offset > source ? offset - 1 : offset)
    }

    /// Lo que ofrece VoiceOver en la cabecera, sin arrastrar: subirla o bajarla un puesto.
    public func cardMoves(at index: Int) -> [CardMove] {
        guard let logs = activeSession?.logs else { return [] }
        return CardMove.allCases.filter { logs.indices.contains(index + $0.step) }
    }

    public func moveCard(at index: Int, _ move: CardMove) async {
        guard cardMoves(at: index).contains(move) else { return }
        await reorder(from: index, to: index + move.step)
    }

    /// «Finalizar entreno»: si falta algo, se marca y se abre la primera tarjeta con errores; si no,
    /// pregunta antes de terminar (`confirmFinish`).
    public func requestFinish() async {
        await commitTyping()
        guard activeSession != nil else { return }
        editing.unfocus()
        guard validateForFinish() else { return }
        isFinishPromptPresented = true
    }

    /// «Finalizar» en el globo: se termina, se borra el pendiente de la rutina, se sube ya y se
    /// vuelve a las rutinas (sin pantalla de entreno terminado: decisión del usuario, 2026-10-31).
    /// Vuelve a validar: los datos pueden haber cambiado mientras el globo estaba abierto.
    public func confirmFinish() async {
        isFinishPromptPresented = false
        guard activeSession != nil, validateForFinish() else { return }
        await complete(on: today, keepAlive: false)
    }

    public func cancelFinish() {
        isFinishPromptPresented = false
    }

    /// El entreno de `day` terminado en el reloj, que ya preguntó allí: se termina sin preguntar,
    /// como con «Finalizar», y la subida pide tiempo al sistema (puede llegar con la app en segundo
    /// plano). `day` es el del entreno, que puede no ser hoy si llega pasada la medianoche. Si falta
    /// algo, se queda abierto y un aviso que no se va solo lo dice.
    public func finishFromWatch(on day: LocalDate) async {
        let isToday = day == today
        if isToday { await commitTyping() }
        guard let session = data.activeWorkout(on: day) else { return }
        guard session.validation.isValid else {
            if isToday {
                _ = validateForFinish(notice: ValidationText.finishedOnWatchButInvalid)
            } else {
                app.notice = ValidationText.finishedOnWatchButInvalid
            }
            return
        }
        await complete(on: day, keepAlive: true)
    }

    /// Las reps cambiadas en el reloj (#156). Si aquí se han cambiado las mismas, vale lo último que llega; lo
    /// que llega del reloj desordenado, no. No toca lo que se esté tecleando. Con el entreno ya terminado,
    /// se sube ya, como al terminarlo.
    func changeRepsFromWatch(_ change: RepsChange) async {
        if let last = repsChangedOnWatch[change.exercise], change.changedAt < last { return }
        repsChangedOnWatch[change.exercise] = change.changedAt
        var data = data
        data.changeReps(change)
        guard data != self.data else { return }
        if data.history.session(on: change.day)?.completed == true {
            _ = await app.finishWorkout(data, keepAlive: true)
        } else {
            await app.update(data)
        }
    }

    /// Termina el entreno de `day` y lo sube ya. Si es el de hoy, se cierra lo abierto y se vuelve
    /// a las rutinas.
    private func complete(on day: LocalDate, keepAlive: Bool) async {
        if day == today {
            isFinishPromptPresented = false
            editing.unfocus()
            editing.clearErrors()
            storedStage = .selector
            openExercise = nil
            workoutStart = nil
        }
        var data = data
        data.finishWorkout(on: day)
        // Si no se puede subir, no se interrumpe: la nube se queda pendiente y se sube sola.
        _ = await app.finishWorkout(data, keepAlive: keepAlive)
    }

    /// Marca los errores del entreno en curso y avisa con `notice`; devuelve si se puede terminar.
    private func validateForFinish(notice: Notice = ValidationText.reviewMarked) -> Bool {
        guard let session = activeSession else { return false }
        guard let first = editing.validate(session.logs) else { return true }
        openExercise = session.logs[first].exerciseID
        app.notice = notice
        return false
    }

    // MARK: - Quitar

    /// "Quitar" (puntual: sin preguntar) o "Quitar de rutina" (pide confirmación).
    public func requestRemoval(at index: Int) async {
        await commitTyping()
        guard let session = activeSession, session.logs.indices.contains(index) else { return }
        let log = session.logs[index]
        if log.oneOff {
            await remove(log.exerciseID, alsoFromRoutine: false)
            return
        }
        removalPrompt = RemovalPrompt(exerciseID: log.exerciseID, title: TodayText.removeTitle,
                                      message: TodayText.removeMessage(exercise: data.catalog.name(of: log.exerciseID),
                                                                       routine: data.routines.name(of: session.routineID)))
    }

    /// Recibe el aviso que se confirma, no lo lee de `removalPrompt`: SwiftUI cierra el diálogo
    /// (`cancelRemoval`) antes de ejecutar la acción del botón.
    public func confirmRemoval(_ prompt: RemovalPrompt) async {
        guard activeSession != nil else { return }
        removalPrompt = nil
        await remove(prompt.exerciseID, alsoFromRoutine: true)
    }

    public func cancelRemoval() {
        removalPrompt = nil
    }

    private func remove(_ exercise: ExerciseID, alsoFromRoutine: Bool) async {
        guard let session = activeSession else { return }
        var data = data
        data.removeFromWorkout(exercise, alsoFromRoutine: alsoFromRoutine, on: today)
        if openExercise == exercise { openExercise = nil }
        editing.arrangeLogs(session.logs.indices.filter { session.logs[$0].exerciseID != exercise })
        await app.update(data)
    }

    // MARK: - Ayudas

    func editLog(at index: Int, _ change: (inout ExerciseLog) -> Void) async {
        await commitTyping()
        guard var session = activeSession, session.logs.indices.contains(index) else { return }
        let before = session.logs[index]
        change(&session.logs[index])
        // Salir de un campo sin cambiar nada no es un cambio que guardar.
        guard session.logs[index] != before else { return }
        var data = data
        data.history.replace(session)
        await app.update(data)
    }
}
