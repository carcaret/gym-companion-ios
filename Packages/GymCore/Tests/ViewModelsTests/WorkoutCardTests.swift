import Domain
import GymCoreTesting
import Presentation
import Testing
@testable import ViewModels

/// La tarjeta del entreno en curso (#135): sobre qué actúa el − / +, duplicar y quitar series, la nota
/// fija y lo que se compara con la vez anterior.
@MainActor
@Suite("Tarjeta del entreno")
struct WorkoutCardTests {
    /// Un ejercicio con tres series (10·9·8 con 50 kg, objetivo 10) hace una semana.
    private func data(_ last: ExerciseLog? = nil, note: String? = nil) -> TrainingData {
        let log = last ?? ExerciseLog(exerciseID: "remo", series: 3, targetReps: 10, actualReps: [10, 9, 8], weight: 50)
        return TrainingData(
            catalog: Catalog([Exercise(id: "remo", name: "Remo", group: .espalda, note: note), Exercise(id: "curl", name: "Curl")]),
            routines: [Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["remo", "curl"])],
            history: [Session(date: SyncFixtures.today.adding(days: -7), routineID: "DIA2", completed: true, logs: [log])]
        )
    }

    private func started(_ data: TrainingData) async -> TodayHarness {
        let today = await TodayHarness.make(data)
        await today.start("DIA2")
        return today
    }

    private func reps(_ today: TodayHarness) -> [Int?] { today.model.activeCards[0].cells.map(\.value) }

    // MARK: - Selección

    @Test("de entrada, el peso; tocar una serie la elige y tocarla otra vez vuelve al peso")
    func selection() async {
        let today = await started(data())
        #expect(today.model.activeCards[0].selected == .weight)
        today.model.focusSeries(1, at: 0)
        #expect(today.model.activeCards[0].selected == .reps(series: 1))
        #expect(today.model.activeCards[0].cells.map(\.isFocused) == [false, true, false])
        #expect(today.model.activeCards[1].selected == .weight)
        today.model.focusSeries(1, at: 0)
        #expect(today.model.activeCards[0].selected == .weight)
    }

    @Test("«Ver ficha» lleva a la de su ejercicio, con el color de la rutina que se entrena")
    func exerciseRoute() async {
        let today = await started(data())
        #expect(today.model.activeCards.map(\.route) == [.exercise("remo", from: "DIA2"), .exercise("curl", from: "DIA2")])
    }

    @Test("el − / + actúa sobre lo elegido")
    func step() async {
        let today = await started(data())
        await today.model.adjust(today.model.activeCards[0].selected, direction: 1, at: 0)
        #expect(today.model.activeCards[0].weight == 55)
        today.model.focusSeries(2, at: 0)
        await today.model.adjust(today.model.activeCards[0].selected, direction: 1, at: 0)
        #expect(reps(today) == [10, 9, 9])
        #expect(today.model.activeCards[0].weight == 55)
    }

    @Test("bajar a 0 quita la serie y elige la que queda en su sitio; la única no se quita")
    func stepToZero() async {
        let today = await started(data(ExerciseLog(exerciseID: "remo", series: 2, targetReps: 1, actualReps: [1, 1], weight: 50)))
        today.model.focusSeries(1, at: 0)
        await today.model.adjust(.reps(series: 1), direction: -1, at: 0)
        #expect(reps(today) == [1])
        #expect(today.model.activeCards[0].selected == .reps(series: 0))
        await today.model.adjust(.reps(series: 0), direction: -1, at: 0)
        #expect(reps(today) == [0])
        #expect(!today.model.activeCards[0].canRemoveSeries)
    }

    // MARK: - Duplicar y quitar

    @Test("duplicar deja la nueva detrás, con sus reps, y la elige; se guarda")
    func duplicate() async {
        let today = await started(data())
        await today.model.duplicateSeries(1, at: 0)
        #expect(reps(today) == [10, 9, 9, 8])
        #expect(today.model.activeCards[0].selected == .reps(series: 2))
        #expect(await today.savedToday?.logs[0].actualReps == [10, 9, 9, 8])
    }

    @Test("quitar una serie; con una sola no hace nada")
    func remove() async {
        let today = await started(data())
        await today.model.removeSeries(2, at: 0)
        #expect(reps(today) == [10, 9])
        #expect(today.model.activeCards[0].selected == .reps(series: 1))
        await today.model.removeSeries(0, at: 0)
        #expect(reps(today) == [9])
        await today.model.removeSeries(0, at: 0)
        #expect(reps(today) == [9])
    }

    @Test("lo tecleado se aplica antes de duplicar")
    func typedBeforeDuplicate() async {
        let today = await started(data())
        today.model.type(.reps(series: 0), text: "12", at: 0)
        await today.model.duplicateSeries(0, at: 0)
        #expect(reps(today) == [12, 12, 9, 8])
    }

    @Test("vaciar el peso lo deja en 0")
    func emptyWeight() async {
        let today = await started(data())
        await today.model.set(.weight, text: "", at: 0)
        #expect(today.model.activeCards[0].weight == 0)
    }

    @Test("lo marcado al terminar sigue en rojo al rellenarlo, hasta volver a terminar")
    func errorsStayUntilFinishing() async {
        let today = await started(data())
        await today.model.set(.reps(series: 1), text: "", at: 0)
        await today.model.requestFinish()
        #expect(today.model.activeCards[0].cells.map(\.hasError) == [false, true, false])
        await today.model.set(.reps(series: 1), text: "10", at: 0)
        #expect(today.model.activeCards[0].cells.map(\.hasError) == [false, true, false])
        await today.model.requestFinish()
        #expect(today.model.activeCards[0].cells.allSatisfy { !$0.hasError })
    }

    @Test("lo marcado sigue en su serie al duplicar y quitar otra, y se va con ella")
    func errorsFollowTheirSeries() async {
        let today = await started(data())
        await today.model.set(.reps(series: 1), text: "", at: 0)
        await today.model.requestFinish()
        await today.model.duplicateSeries(0, at: 0)
        #expect(today.model.activeCards[0].cells.map(\.hasError) == [false, false, true, false])
        await today.model.removeSeries(0, at: 0)
        #expect(today.model.activeCards[0].cells.map(\.hasError) == [false, true, false])
        await today.model.removeSeries(1, at: 0)
        #expect(today.model.activeCards[0].cells.map(\.hasError) == [false, false])
    }

    // Antes iba por el puesto (2026-12-29): al subir otro, se marcaba el que quedaba en su sitio.
    @Test("lo marcado sigue en su ejercicio al arrastrarlo, y se va al cambiarlo por otro")
    func errorsFollowTheirExercise() async {
        let today = await TodayHarness.started()
        let marked = today.model.activeCards[0].exerciseID
        await today.model.set(.reps(series: 0), text: "", at: 0)
        await today.model.requestFinish()
        #expect(withErrors(today) == [marked])
        await today.model.reorder(from: 0, to: 1)
        #expect(today.model.activeCards[1].exerciseID == marked)
        #expect(withErrors(today) == [marked])
        await today.model.reorder(from: 0, to: 2)
        #expect(withErrors(today) == [marked])
        today.model.picker.openToSwap(at: 0)
        await today.model.picker.choose("sentadilla")
        #expect(withErrors(today).isEmpty)
    }

    @Test("quitar un ejercicio no quita lo marcado en los demás")
    func errorsStayWhenRemovingAnother() async {
        let today = await TodayHarness.started()
        let removed = today.model.activeCards[0].exerciseID
        let marked = today.model.activeCards[1].exerciseID
        await today.model.set(.reps(series: 0), text: "", at: 0)
        await today.model.set(.reps(series: 0), text: "", at: 1)
        await today.model.requestFinish()
        #expect(withErrors(today) == [removed, marked])
        await today.model.requestRemoval(at: 0)
        if let prompt = today.model.removalPrompt { await today.model.confirmRemoval(prompt) }
        #expect(withErrors(today) == [marked])
    }

    private func withErrors(_ today: TodayHarness) -> [ExerciseID] {
        today.model.activeCards.filter { !$0.errors.isEmpty }.map(\.exerciseID)
    }

    // MARK: - La vez anterior

    @Test("cada serie dice lo de la vez anterior, y la que no había, que es nueva")
    func previous() async {
        let today = await started(data())
        #expect(today.model.activeCards[0].cells.map(\.previous) == ["antes 10", "antes 9", "antes 8"])
        #expect(today.model.activeCards[0].previousSeries == nil)
        await today.model.duplicateSeries(2, at: 0)
        #expect(today.model.activeCards[0].cells.map(\.previous) == ["antes 10", "antes 9", "antes 8", "nueva"])
        #expect(today.model.activeCards[0].previousSeries == "Antes, 3 series")
        // Sin una vez anterior, todas son nuevas y no hay con qué comparar cuántas.
        #expect(today.model.activeCards[1].cells.allSatisfy { $0.previous == "nueva" })
        #expect(today.model.activeCards[1].previousSeries == nil)
    }

    @Test("el color, el grupo y el récord")
    func look() async {
        let today = await started(data())
        let card = today.model.activeCards[0]
        #expect(card.day == .day2)
        #expect(card.group == .espalda)
        #expect(!card.hasRecord)
        await today.model.adjust(.weight, direction: 1, at: 0)
        #expect(today.model.activeCards[0].hasRecord)
        // La primera vez no hay nada que batir.
        await today.model.set(.weight, text: "20", at: 1)
        #expect(!today.model.activeCards[1].hasRecord)
    }

    // MARK: - La nota

    @Test("la nota tecleada se guarda en el ejercicio al salir del campo, y vacía se quita")
    func note() async {
        let today = await started(data(note: "Banco a 30"))
        #expect(today.model.activeCards[0].note == "Banco a 30")
        #expect(today.model.activeCards[1].note == nil)
        today.model.typeNote("Banco a 45 ", at: 0)
        #expect(today.model.activeCards[0].note == "Banco a 30")
        await today.model.commitTyping()
        #expect(today.model.activeCards[0].note == "Banco a 45")
        #expect(await today.saved?.catalog["remo"]?.note == "Banco a 45")
        today.model.typeNote("", at: 0)
        await today.model.commitTyping()
        #expect(today.model.activeCards[0].note == nil)
    }

    @Test("la nota sigue a su ejercicio aunque cambie de sitio antes de guardarse")
    func noteFollowsExercise() async {
        let today = await started(data())
        today.model.typeNote("Agarre ancho", at: 0)
        await today.model.reorder(from: 0, to: 1)
        #expect(today.model.activeCards.map(\.note) == [nil, "Agarre ancho"])
    }

    // MARK: - La cabecera

    @Test("el nombre corto, el color, los ejercicios y el récord; sin entreno, nada")
    func header() async {
        let today = await TodayHarness.make(data())
        #expect(today.model.workoutHeader == nil)
        await today.start("DIA2")
        #expect(today.model.workoutHeader == TodayModel.WorkoutHeader(title: "Día 2", day: .day2, exercises: 2, hasRecord: false))
    }

    @Test("el tiempo cuenta desde que empieza, y al terminar no hay")
    func elapsed() async {
        let today = await TodayHarness.make(data())
        var now = Duration.seconds(100)
        today.model.uptime = { now }
        #expect(today.model.elapsed == nil)
        await today.start("DIA2")
        now += .seconds(65)
        #expect(today.model.elapsed == .seconds(65))
        await today.finish()
        #expect(today.model.elapsed == nil)
    }

    @Test("al abrir la app con el entreno empezado, el tiempo sale solo si se sabe desde cuándo")
    func recovered() async {
        let before = await started(data())
        let today = await TodayHarness.make(before.app.data!)
        var now = Duration.seconds(5)
        today.model.uptime = { now }
        #expect(today.model.hasActiveWorkout)
        #expect(today.model.elapsed == nil)
        today.model.recoverStart(elapsed: .seconds(600))
        now += .seconds(1)
        #expect(today.model.elapsed == .seconds(601))
        // Ya se sabe: no se cambia.
        today.model.recoverStart(elapsed: .seconds(5))
        #expect(today.model.elapsed == .seconds(601))
    }
}

/// Lo mismo al editar una sesión del Historial, con las mismas piezas.
@MainActor
@Suite("Tarjeta al editar el Historial")
struct HistoryCardEditingTests {
    @Test("duplicar, quitar y el − / + sobre una serie, sin guardar hasta la ✓")
    func series() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let before = history.model.editorCards[0].cells.map(\.value)
        history.model.duplicateSeries(0, at: 0)
        #expect(history.model.editorCards[0].cells.map(\.value) == [before[0]] + before)
        #expect(history.model.editorCards[0].selected == .reps(series: 1))
        history.model.removeSeries(1, at: 0)
        #expect(history.model.editorCards[0].cells.map(\.value) == before)
        #expect(!history.model.hasChanges)
        history.model.adjust(.reps(series: 0), direction: 1, at: 0)
        #expect(history.model.editorCards[0].cells[0].value == before[0].map { $0 + 1 })
        #expect(history.model.hasChanges)
    }

    @Test("lo de «antes» es la sesión anterior a la que se edita, no la de hoy")
    func previous() async throws {
        let history = await HistoryHarness.make()
        let first = try #require(history.model.rows.last)
        history.model.open(first.date)
        #expect(history.model.cards[0].cells.allSatisfy { $0.previous == "nueva" })
    }
}
