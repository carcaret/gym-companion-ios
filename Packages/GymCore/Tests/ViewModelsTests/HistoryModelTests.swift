import Application
import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

// Las reps se separan con «·» y la serie vacía es «—» (cambiado con la aprobación del usuario,
// 2026-10-27; en la PWA, «10-8-10» y «10---8»).

// tests/e2e/history-full.spec.js. La primera sesión de la lista es la del 2024-01-10 (Sentadilla).
@MainActor
@Suite("Historial completo")
struct HistoryFullTests {
    @Test("click en entry muestra detalle con ejercicios")
    func detail() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[0].date)
        #expect(!history.model.cards.isEmpty)
    }

    @Test("detalle muestra peso, series, reps por ejercicio")
    func summary() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[0].date)
        let subtitle = history.model.cards[0].subtitle
        #expect(subtitle.contains("kg"))
        // Sin «series×objetivo» y con todas las reps (aprobado por el usuario, 2026-10-31).
        #expect(subtitle.contains("8·8·8"))
        #expect(!subtitle.contains("×"))
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): abrir la tarjeta
    // enseña lo guardado; los controles salen al tocar «Editar».
    @Test("tap en card expande y muestra controles de edicion")
    func expand() async {
        let history = await HistoryHarness.make()
        history.openFirstAndExpand()
        #expect(history.model.cards[0].isOpen)
        #expect(!history.model.cards[0].isEditable)
        history.model.startEditing()
        #expect(history.model.editorCards[0].isEditable)
    }

    @Test("segundo tap en card colapsa el body")
    func collapse() async {
        let history = await HistoryHarness.make()
        history.openFirstAndExpand()
        history.model.toggleCard(0)
        #expect(history.model.cards.allSatisfy { !$0.isOpen })
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): un solo «OK» para
    // toda la sesión, que dice si hay cambios (`hasChanges`), en vez de un «Guardar» por tarjeta.
    @Test("boton Guardar no aparece antes de modificar nada")
    func noSaveYet() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        #expect(!history.model.hasChanges)
        #expect(!history.model.editorCards[0].isDirty)
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): como el anterior.
    @Test("boton Guardar aparece al modificar un valor")
    func saveAppears() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "75", at: 0)
        #expect(history.model.hasChanges)
        #expect(history.model.editorCards[0].isDirty)
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): «OK» guarda y vuelve
    // a solo lectura (la tarjeta sigue como estaba, abierta).
    @Test("guardar actualiza subtitulo y colapsa la card")
    func save() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "75", at: 0)
        await history.model.finishEditing()
        #expect(!history.model.isEditing)
        #expect(!history.model.cards[0].isEditable)
        #expect(history.model.cards[0].subtitle.contains("75"))
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): cerrar una tarjeta ya
    // no descarta nada: lo cambiado se conserva hasta «OK» o «Cancelar».
    @Test("colapsar sin guardar descarta cambios y muestra valor original al reexpandir")
    func discardOnCollapse() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "999", at: 0)
        history.model.toggleCard(0)
        history.model.toggleCard(0)
        #expect(history.model.editorCards[0].weight == 999)
        #expect(history.model.hasChanges)
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): se edita en una hoja que
    // tapa las pestañas y la flecha; para salir con cambios, «Cancelar» pregunta, y descartar deja
    // lo guardado al volver.
    @Test("navegar atras sin guardar descarta cambios")
    func discardOnBack() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let original = history.model.editorCards[0].weight
        history.model.set(.weight, text: "999", at: 0)
        history.model.requestClose()
        #expect(history.model.isDiscardPromptPresented)
        history.model.discardChanges()
        history.model.back()
        #expect(history.model.selectedDate == nil)
        history.openFirstAndExpand()
        #expect(history.model.cards[0].weight == original)
        #expect(!history.model.isEditing)
    }

    @Test("eliminar entry confirmar desaparece de la lista")
    func delete() async throws {
        let history = await HistoryHarness.make()
        let initial = history.model.rows.count
        await history.model.requestDelete(history.model.rows[0].date)
        #expect(history.model.deletePrompt?.title.contains("Borrar") == true)
        try await history.model.confirmDelete(#require(history.model.deletePrompt))
        #expect(history.model.rows.count == initial - 1)
        #expect(await history.saved?.history.count == initial - 1)
    }

    /// Al pulsar "Borrar", SwiftUI cierra el diálogo (su `isPresented` pasa a `false`, que lo
    /// descarta) antes de ejecutar la acción del botón: el borrado no puede depender del aviso.
    @Test("borrar desde el diálogo, que se cierra antes de la acción, borra la sesión")
    func deleteAfterDialogDismissal() async throws {
        let history = await HistoryHarness.make()
        let initial = history.model.rows.count
        let date = history.model.rows[0].date
        await history.model.requestDelete(date)
        let prompt = try #require(history.model.deletePrompt)
        history.model.cancelDelete()
        await history.model.confirmDelete(prompt)
        #expect(!history.model.rows.contains { $0.date == date })
        #expect(await history.saved?.history.count == initial - 1)
        // Sin aviso: la fila ya no está (quitado con la aprobación del usuario, 2026-10-26).
        #expect(history.app.notice == nil)
    }

    @Test("eliminar entry cancelar sigue en la lista")
    func cancelDelete() async {
        let history = await HistoryHarness.make()
        let initial = history.model.rows.count
        await history.model.requestDelete(history.model.rows[0].date)
        history.model.cancelDelete()
        #expect(history.model.rows.count == initial)
    }

    @Test("volver desde detalle vuelve a la lista")
    func back() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[0].date)
        history.model.back()
        #expect(history.model.selectedDate == nil)
        #expect(!history.model.rows.isEmpty)
    }

    @Test("navegar a entry A → volver → entry B no muestra datos de A")
    func noLeak() async {
        let history = await HistoryHarness.make()
        #expect(history.model.rows.count == 3)
        history.model.open(history.model.rows[0].date)
        #expect(history.model.cards.map(\.title) == ["Sentadilla"])
        history.model.back()
        history.model.open(history.model.rows[1].date)
        #expect(history.model.cards.map(\.title) == ["Press Banca", "Curl Bíceps"])
    }

    @Test("subtitulo se actualiza al modificar peso sin guardar")
    func liveSubtitle() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let before = history.model.editorCards[0].subtitle
        history.model.set(.weight, text: "123", at: 0)
        let after = history.model.editorCards[0].subtitle
        #expect(after.contains("123"))
        #expect(after != before)
    }

    @Test("boton + de peso actualiza el input de peso")
    func plusWeight() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let initial = history.model.editorCards[0].weight
        history.model.adjust(.weight, direction: 1, at: 0)
        #expect(history.model.editorCards[0].weight == initial + 5)
    }

    @Test("boton - de peso actualiza el input de peso")
    func minusWeight() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let initial = history.model.editorCards[0].weight
        history.model.adjust(.weight, direction: -1, at: 0)
        #expect(history.model.editorCards[0].weight == max(0, initial - 5))
    }

    // Duplicando la última (decisión del usuario, 2026-12-27).
    @Test("boton + de series actualiza el input de series")
    func plusSeries() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let initial = history.model.editorCards[0].series
        history.model.duplicateSeries(initial - 1, at: 0)
        #expect(history.model.editorCards[0].series == initial + 1)
    }

    // Con el − / +, que sustituye a los chips (decisión del usuario, 2026-12-27).
    @Test("chip de serie en historial abre chip strip y permite cambiar rep")
    func reps() async throws {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.focusSeries(0, at: 0)
        let reps = try #require(history.model.editorCards[0].cells[0].value)
        history.model.adjust(history.model.editorCards[0].selected, direction: -1, at: 0)
        #expect(history.model.editorCards[0].cells[0].text == "\(reps - 1)")
        #expect(history.model.hasChanges)
    }
}

@MainActor
@Suite("Historial: lista")
struct HistoryListTests {
    @Test("de la más reciente a la más antigua, con rutina, fecha y resumen")
    func rows() async {
        let history = await HistoryHarness.make()
        let rows = history.model.rows
        #expect(rows.map(\.date.iso) == ["2024-01-10", "2024-01-08", "2024-01-05"])
        // Más corta desde el rediseño (#136): el nombre corto de la rutina, sin el mes ni el recuento.
        #expect(rows[1].routine == "Día 1")
        #expect(rows[1].day == "8")
        #expect(rows[1].summary == "Press Banca, Curl Bíceps")
    }

    // Propio de la app (2026-10-27): por meses, como Fotos o Fitness.
    @Test("las sesiones van en secciones por mes, de la más reciente a la más antigua")
    func sections() async {
        let data = TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca")]),
            routines: [Routine(id: "DIA1", name: "Día 1", exerciseIDs: ["press_banca"])],
            history: ["2026-09-30", "2026-10-02", "2025-12-15", "2026-10-20"].map {
                Session(date: LocalDate(iso: $0)!, routineID: "DIA1", completed: true, logs: [])
            }
        )
        let history = await HistoryHarness.make(data)
        #expect(history.model.sections.map(\.title) == ["Octubre de 2026", "Septiembre de 2026", "Diciembre de 2025"])
        #expect(history.model.sections.map { $0.rows.map(\.date.iso) } == [["2026-10-20", "2026-10-02"], ["2026-09-30"], ["2025-12-15"]])
    }

    @Test("cada sesión lleva el color de su rutina")
    func tint() async {
        let history = await HistoryHarness.make()
        #expect(history.model.rows[1].tint == .day1)
    }

    @Test("sin sesiones, la lista está vacía (y la vista dice que no hay)")
    func empty() async {
        let history = await HistoryHarness.make(TrainingData())
        #expect(history.model.rows.isEmpty)
        #expect(HistoryText.empty == "No hay sesiones registradas")
    }

    @Test("el resumen de una sesión larga dice cuántos ejercicios más hay")
    func longSummary() {
        #expect(HistoryText.shortSummary(["A", "B", "C", "D", "E"]) == "A, B y 3 más")
    }

    @Test("el título del detalle es la rutina y la fecha larga")
    func detailTitle() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[1].date)
        // La rutina de título y la fecha debajo (la PWA: las dos en una línea con «—»; cambio
        // aprobado por el usuario, 2026-10-27).
        #expect(history.model.detailTitle == "Día 1")
        #expect(history.model.detailSubtitle == "lun, 8 ene 2024")
    }

    @Test("cerrar el detalle enseña la lista")
    func appear() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[0].date)
        history.model.back()
        #expect(history.model.selectedDate == nil)
    }
}

// tests/e2e/history-incomplete.spec.js
@MainActor
@Suite("Historial — entrenos incompletos")
struct HistoryIncompleteTests {
    private static let incompleteDate = LocalDate(iso: "2026-04-24")!
    private static let completeDate = LocalDate(iso: "2026-04-23")!

    private func make() async -> HistoryHarness {
        await HistoryHarness.make(TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca"), Exercise(id: "curl_biceps", name: "Curl Bíceps")]),
            routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca", "curl_biceps"]),
                       Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["press_banca"]),
                       Routine(id: "DIA3", name: "Full Body - Día 3", exerciseIDs: ["curl_biceps"])],
            history: [
                Session(date: Self.incompleteDate, routineID: "DIA1", completed: false, logs: [
                    ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [nil, nil, nil], weight: 60),
                ]),
                Session(date: Self.completeDate, routineID: "DIA2", completed: true, logs: [
                    ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 10, 10], weight: 65),
                ]),
            ]
        ))
    }

    private func row(_ history: HistoryHarness, _ date: LocalDate) -> HistoryModel.Row? {
        history.model.rows.first { $0.date == date }
    }

    @Test("card incompleta: tiene fondo y borde azulado")
    func incompleteTint() async {
        #expect(row(await make(), Self.incompleteDate)?.isIncomplete == true)
    }

    @Test("card incompleta: tiene icono de pausa en .day-info-top")
    func incompletePause() async {
        #expect(row(await make(), Self.incompleteDate)?.isIncomplete == true)
    }

    @Test("card completa: NO tiene tinte azulado")
    func completeNoTint() async {
        #expect(row(await make(), Self.completeDate)?.isIncomplete == false)
    }

    @Test("card completa: NO tiene icono de pausa en .day-info-top")
    func completeNoPause() async {
        #expect(row(await make(), Self.completeDate)?.isIncomplete == false)
    }

    @Test("detalle entreno incompleto: header muestra badge \"Incompleto\"")
    func incompleteBadge() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        #expect(history.model.isIncomplete)
        #expect(HistoryText.incomplete == "Incompleto")
    }

    @Test("detalle entreno completo: header NO muestra badge \"Incompleto\"")
    func completeNoBadge() async {
        let history = await make()
        history.model.open(Self.completeDate)
        #expect(!history.model.isIncomplete)
    }

    @Test("detalle entreno incompleto: muestra botón \"Completar entreno\"")
    func completeButton() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        #expect(history.model.isIncomplete)
        #expect(HistoryText.completeWorkout == "Completar entreno")
    }

    @Test("detalle entreno completo: NO muestra botón \"Completar entreno\"")
    func noCompleteButton() async {
        let history = await make()
        history.model.open(Self.completeDate)
        #expect(!history.model.isIncomplete)
    }

    @Test("detalle entreno completo: botones en view-nav-actions (solo Volver)")
    func onlyBack() async {
        let history = await make()
        history.model.open(Self.completeDate)
        #expect(!history.model.isIncomplete)
    }

    @Test("detalle entreno incompleto: botón Volver regresa a la lista")
    func back() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        history.model.back()
        #expect(history.model.selectedDate == nil)
    }

    // Cambiado con la aprobación del usuario (2026-10-27): en iOS una acción no cambia de pestaña
    // sola; se queda en el detalle, ya terminado (sin la etiqueta ni el botón).
    @Test("botón \"Completar entreno\" navega al tab Hoy")
    func navigatesToToday() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        await history.model.completeWorkout()
        #expect(history.model.selectedDate == Self.incompleteDate)
        #expect(!history.model.isIncomplete)
    }

    @Test("botón \"Completar entreno\" marca el entreno como completado en DB")
    func marksCompleted() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        await history.model.completeWorkout()
        #expect(await history.saved?.history.session(on: Self.incompleteDate)?.completed == true)
    }

    @Test("tras completar, el entreno ya no aparece con tinte azul en historial")
    func noTintAfter() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        await history.model.completeWorkout()
        history.model.back()
        #expect(history.model.rows.allSatisfy { !$0.isIncomplete })
    }

    @Test("badge \"Incompleto\" aparece debajo del título, no incrustado en él")
    func badgeSeparate() async {
        let history = await make()
        history.model.open(Self.incompleteDate)
        // La fecha va ahora en el subtítulo (cambio aprobado por el usuario, 2026-10-27).
        #expect(!history.model.detailSubtitle.isEmpty)
        #expect(!history.model.detailTitle.contains("Incompleto"))
        #expect(!history.model.detailSubtitle.contains("Incompleto"))
        #expect(history.model.isIncomplete)
    }
}

// tests/e2e/validation-history.spec.js
@MainActor
@Suite("Validación en edición de Historial")
struct HistoryValidationTests {
    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): «OK» en vez del
    // «Guardar» de la tarjeta.
    @Test("expandir entry → todo correcto → guardar se cierra normalmente")
    func saveCloses() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "\(Int(history.model.editorCards[0].weight) + 5)", at: 0)
        await history.model.finishEditing()
        #expect(!history.model.isEditing)
        #expect(history.app.notice == nil)
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): se rellenan al
    // editar; en solo lectura se ve lo guardado (la serie vacía, vacía).
    @Test("entry con reps.actual vacío → al expandir se rellenan con expected")
    func prefill() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows.last!.date)
        history.model.toggleCard(0)
        #expect(history.model.cards[0].cells[0].value == nil)
        history.model.startEditing()
        #expect(history.model.editorCards[0].cells[0].text == "10")
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): «Cancelar» en vez de
    // cerrar la tarjeta.
    @Test("entry con reps.actual vacío → colapsar sin guardar → reexpandir → sigue rellenando con expected")
    func prefillAgain() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows.last!.date)
        history.model.toggleCard(0)
        history.model.startEditing()
        #expect(history.model.editorCards[0].cells[0].text == "10")
        history.model.requestClose()
        // Rellenar no cuenta como cambio: sale sin preguntar.
        #expect(!history.model.isDiscardPromptPresented)
        history.model.startEditing()
        #expect(history.model.editorCards[0].cells[0].text == "10")
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): «OK».
    @Test("guardar persiste cambio en localStorage")
    func persists() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "77", at: 0)
        await history.model.finishEditing()
        #expect(await history.saved?.history.session(on: LocalDate(iso: "2024-01-10")!)?.logs[0].weight == 77)
    }

    // Cambiado con la aprobación del usuario (2026-10-27, modo «Editar»): «Cancelar» y
    // «Descartar cambios» en vez de cerrar la tarjeta.
    @Test("colapsar sin guardar NO persiste cambio en localStorage")
    func notPersisted() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let original = history.model.editorCards[0].weight
        history.model.set(.weight, text: "999", at: 0)
        history.model.requestClose()
        #expect(history.model.isDiscardPromptPresented)
        history.model.discardChanges()
        #expect(!history.model.isEditing)
        #expect(history.model.selectedDate != nil)
        #expect(history.model.cards[0].weight == original)
        #expect(await history.saved?.history.session(on: LocalDate(iso: "2024-01-10")!)?.logs[0].weight == original)
    }
}

// Propio de la app (2026-10-27): el detalle es de solo lectura y se corrige con «Editar», como en
// Contactos; «Cancelar» con cambios pregunta antes de tirarlos.
@MainActor
@Suite("Historial — modo Editar")
struct HistoryEditingTests {
    @Test("en solo lectura los controles no cambian nada")
    func readOnly() async {
        let history = await HistoryHarness.make()
        history.openFirstAndExpand()
        let weight = history.model.cards[0].weight
        history.model.adjust(.weight, direction: 1, at: 0)
        history.model.set(.weight, text: "999", at: 0)
        history.model.set(.reps(series: 0), text: "1", at: 0)
        history.model.duplicateSeries(0, at: 0)
        history.model.removeSeries(0, at: 0)
        #expect(history.model.cards[0].weight == weight)
        #expect(!history.model.hasChanges)
    }

    @Test("cancelar sin cambios sale sin preguntar")
    func cancelClean() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.requestClose()
        #expect(!history.model.isEditing)
        #expect(!history.model.isDiscardPromptPresented)
    }

    @Test("mientras se edita, el detalle de debajo sigue como estaba")
    func detailUntouched() async {
        let history = await HistoryHarness.make()
        history.openFirstAndExpand()
        let detail = history.model.cards
        history.model.startEditing()
        #expect(history.model.cards == detail)
        history.model.set(.weight, text: "88", at: 0)
        #expect(history.model.cards == detail)
        #expect(history.model.editorCards[0].weight == 88)
    }

    @Test("al cerrarla, la hoja se queda como estaba mientras baja; la siguiente vez, lo guardado")
    func editorWhileClosing() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        let saved = history.model.cards[0].weight
        history.model.set(.weight, text: "88", at: 0)
        history.model.focusSeries(1, at: 0)
        let editor = history.model.editorCards
        history.model.requestClose()
        history.model.discardChanges()
        #expect(!history.model.isEditing)
        #expect(history.model.editorCards == editor)
        history.model.startEditing()
        #expect(history.model.editorCards[0].weight == saved)
    }

    @Test("seguir editando conserva lo cambiado")
    func keepEditing() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "88", at: 0)
        history.model.requestClose()
        history.model.keepEditing()
        #expect(history.model.isEditing)
        #expect(!history.model.isDiscardPromptPresented)
        #expect(history.model.editorCards[0].weight == 88)
    }

    @Test("lo tecleado sin salir del campo cuenta al cancelar y al aceptar")
    func typing() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.type(.weight, text: "66", at: 0)
        history.model.requestClose()
        #expect(history.model.isDiscardPromptPresented)
        history.model.keepEditing()
        history.model.type(.weight, text: "67", at: 0)
        await history.model.finishEditing()
        #expect(await history.saved?.history.session(on: LocalDate(iso: "2024-01-10")!)?.logs[0].weight == 67)
    }

    @Test("OK guarda todas las tarjetas cambiadas de una vez")
    func savesAll() async {
        let history = await HistoryHarness.make()
        let date = history.model.rows[1].date
        history.model.open(date)
        history.model.startEditing()
        history.model.set(.weight, text: "41", at: 0)
        history.model.set(.weight, text: "12", at: 1)
        await history.model.finishEditing()
        let logs = await history.saved?.history.session(on: date)?.logs
        #expect(logs?.map(\.weight) == [41, 12])
    }

    // Revisión del 2026-10-27: «OK» escribía el relleno de las series vacías en todas las
    // tarjetas, también en las que no se tocaron.
    @Test("OK guarda solo las tarjetas cambiadas: las demás conservan sus series vacías")
    func savesOnlyChanged() async throws {
        let date = LocalDate(iso: "2026-10-20")!
        let data = TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca"), Exercise(id: "remo", name: "Remo")]),
            routines: [Routine(id: "DIA1", name: "Día 1", exerciseIDs: ["press_banca", "remo"])],
            history: [Session(date: date, routineID: "DIA1", completed: false, logs: [
                ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 9, nil], weight: 60),
                ExerciseLog(exerciseID: "remo", series: 3, targetReps: 12, actualReps: [nil, nil, nil], weight: 40),
            ])]
        )
        let history = await HistoryHarness.make(data)
        history.model.open(date)
        history.model.startEditing()
        history.model.set(.weight, text: "62,5", at: 0)
        await history.model.finishEditing()
        let logs = try #require(await history.saved?.history.session(on: date)?.logs)
        #expect(logs[0].weight == 62.5)
        #expect(logs[0].actualReps == [10, 9, 10], "La tarjeta cambiada se guarda como se veía al editarla")
        #expect(logs[1].actualReps == [nil, nil, nil], "La que no se tocó, tal cual")
    }

    // Revisión del 2026-10-27: si la sesión cambia mientras se edita (el entreno en curso, otra
    // rutina hoy, lo bajado de GitHub), «OK» la machacaba con la copia vieja.
    @Test("si la sesión cambia mientras se edita, OK no la pisa y lo dice")
    func changedWhileEditing() async throws {
        let history = await HistoryHarness.make()
        let date = history.model.rows[0].date
        history.model.open(date)
        history.model.startEditing()
        history.model.set(.weight, text: "99", at: 0)
        var data = try #require(history.app.data)
        let position = try #require(data.history.firstIndex { $0.date == date })
        data.history[position].logs[0].actualReps = [12, 12, 12]
        await history.app.update(data)
        await history.model.finishEditing()
        #expect(!history.model.isEditing)
        #expect(history.app.notice == HistoryText.changedWhileEditing)
        let log = try #require(await history.saved?.history.session(on: date)?.logs[0])
        #expect(log.actualReps == [12, 12, 12])
        #expect(log.weight != 99)
    }

    @Test("OK sin cambios no escribe nada")
    func okClean() async {
        let history = await HistoryHarness.make()
        let before = await history.saved
        history.model.open(history.model.rows.last!.date)
        history.model.startEditing()
        await history.model.finishEditing()
        #expect(!history.model.isEditing)
        // El relleno de las series vacías no se guarda solo por mirar.
        #expect(await history.saved == before)
    }

    @Test("descartar desde el diálogo, que se cierra antes de la acción, descarta igual")
    func discardAfterDialogDismissal() async throws {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.set(.weight, text: "999", at: 0)
        history.model.requestClose()
        #expect(history.model.isDiscardPromptPresented)
        history.model.keepEditing()
        history.model.discardChanges()
        #expect(!history.model.isEditing)
        #expect(history.model.selectedDate != nil, "Descartar cierra la hoja y deja el detalle")
    }

    @Test("cerrar el detalle no deja nada a medias")
    func reselectClean() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.back()
        #expect(history.model.selectedDate == nil)
        #expect(!history.model.isEditing)
    }

    @Test("abrir otra sesión no arrastra la edición de la anterior")
    func reopen() async {
        let history = await HistoryHarness.make()
        history.openFirstAndEdit()
        history.model.back()
        history.model.open(history.model.rows[1].date)
        #expect(!history.model.isEditing)
        #expect(!history.model.hasChanges)
    }
}

// tests/e2e/view-nav-buttons.spec.js, la parte del detalle del historial.
@MainActor
@Suite("Botones de navegación en vistas (Volver + Ejercicio)")
struct HistoryNavigationButtonsTests {
    @Test("history detail: botón Volver vuelve a la lista de historial")
    func back() async {
        let history = await HistoryHarness.make()
        history.model.open(history.model.rows[0].date)
        history.model.back()
        #expect(history.model.selectedDate == nil)
        #expect(!history.model.rows.isEmpty)
    }
}

/// Las sesiones de los e2e de la tira: hace 200, 14 y 7 días, todas de press banca en DIA1.
private func recentHistory() -> TrainingData {
    let today = SyncFixtures.today
    func session(_ daysAgo: Int, _ actual: [Int?], _ weight: Double) -> Session {
        Session(date: today.adding(days: -daysAgo), routineID: "DIA1", completed: true,
                logs: [ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: actual, weight: weight)])
    }
    return TrainingData(
        catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca"), Exercise(id: "curl_biceps", name: "Curl Bíceps"),
                          Exercise(id: "sentadilla", name: "Sentadilla")]),
        routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca", "curl_biceps"]),
                   Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["sentadilla"]),
                   Routine(id: "DIA3", name: "Full Body - Día 3", exerciseIDs: ["press_banca", "sentadilla"])],
        history: [session(200, [10, 10, 10], 50), session(14, [10, 10, 8], 55), session(7, [12, 11, 10], 60)]
    )
}

@MainActor
private func stripOfFirstCard(_ data: TrainingData) async throws -> (TodayHarness, HistoryStripContent) {
    let today = await TodayHarness.make(data)
    await today.start("DIA1")
    today.model.toggleCard("press_banca")
    return (today, try #require(today.model.activeCards[0].strip))
}

// tests/e2e/history-strip.spec.js
@MainActor
@Suite("History strip (franja de últimas sesiones)")
struct HistoryStripE2ETests {
    @Test("renderiza 6 columnas semanales en el card del ejercicio")
    func sixColumns() async throws {
        #expect(try await stripOfFirstCard(recentHistory()).1.bars.count == 6)
    }

    @Test("W-5/W-4/W-3 quedan vacías (no hay sesión) y W-2/W-1 con datos")
    func emptyAndFull() async throws {
        let bars = try await stripOfFirstCard(recentHistory()).1.bars
        #expect(bars.prefix(3).allSatisfy { $0.kind == .empty })
        #expect(bars[3].kind != .empty)
        #expect(bars[4].kind != .empty)
    }

    @Test("sesiones fuera de la ventana de 6 semanas no ocupan bucket W-5")
    func outsideWindow() async throws {
        #expect(try await stripOfFirstCard(recentHistory()).1.bars[0].kind == .empty)
    }

    @Test("tooltip en 2 líneas: \"e1RM Xkg\\n<peso>kg · <reps>\"")
    func tooltip() async throws {
        let bars = try await stripOfFirstCard(recentHistory()).1.bars
        guard let w1 = bars[4].session?.detail, let w2 = bars[3].session?.detail else {
            Issue.record("faltan barras")
            return
        }
        // Los kilos con espacio y coma decimal, como en el resto de la app (la PWA: "84kg",
        // "73.3kg"); cambio aprobado por el usuario, 2026-10-27.
        #expect(w1.tooltip == "e1RM 84 kg\n60 kg · 12·11·10")
        #expect(bars[4].accessibilityText == "e1RM 84 kg · 60 kg · 12·11·10 · objetivo 30 reps")
        #expect(w2.tooltip == "e1RM 73,3 kg\n55 kg · 10·10·8")
    }

    // La altura son las reps hechas, no el e1RM (cambio aprobado por el usuario, 2026-12-03): aquí
    // la de más e1RM (60 kg · 12·11·10) es también la de más reps.
    @Test("barra más alta corresponde a la sesión con mayor e1RM")
    func tallest() async throws {
        let bars = try await stripOfFirstCard(recentHistory()).1.bars
        guard let h1 = bars[4].session?.done, let h2 = bars[3].session?.done else {
            Issue.record("faltan barras")
            return
        }
        #expect(h1 > h2)
    }

    @Test("barras vacías no tienen atributo data-tooltip")
    func emptyNoTooltip() async throws {
        let bars = try await stripOfFirstCard(recentHistory()).1.bars
        #expect(bars.filter { $0.kind == .empty }.allSatisfy { $0.dateLabel.isEmpty })
    }

    @Test("el bucket W0 muestra la fecha de hoy durante entreno activo (precarga rellena actuals)")
    func today() async throws {
        let bar = try #require(try await stripOfFirstCard(recentHistory()).1.bars.last)
        #expect(bar.dateLabel == DateText.short(SyncFixtures.today))
        #expect(bar.isCurrent)
    }
}

// tests/e2e/bar-colors.spec.js
@MainActor
@Suite("Colores de barras del history strip")
struct BarColorsE2ETests {
    private func data() -> TrainingData {
        let today = SyncFixtures.today
        return TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca")]),
            routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca"]),
                       Routine(id: "DIA2", name: "Full Body - Día 2"), Routine(id: "DIA3", name: "Full Body - Día 3")],
            history: [
                Session(date: today.adding(days: -14), routineID: "DIA1", completed: true,
                        logs: [ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 10, 8], weight: 60)]),
                Session(date: today.adding(days: -7), routineID: "DIA1", completed: true,
                        logs: [ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [12, 11, 10], weight: 60)]),
            ]
        )
    }

    // La tira ya no tiene colores (cambio aprobado por el usuario, 2026-12-03) ni raya del objetivo
    // (2026-12-27): se comparan las alturas, y lo que falta hoy lo dice la cabecera.
    // En la PWA, azul y verde (naranja en la app).
    @Test("sesión cumplida → barra AZUL (B > G); sesión por debajo → barra VERDE (G > B)")
    func blueAndGreen() async throws {
        let bars = try await stripOfFirstCard(data()).1.bars
        let met = try #require(bars[4].session)
        let below = try #require(bars[3].session)
        #expect(met.done > below.done)
    }

    @Test("barra activa con reps en objetivo (precarga [12,11,10]) → AZUL")
    func currentBlue() async throws {
        let strip = try await stripOfFirstCard(data()).1
        let bar = try #require(strip.bars.last?.session)
        #expect(bar.done == 1)
        #expect(strip.status == .met)
    }

    @Test("bajar una rep por debajo del objetivo recolorea la barra activa a VERDE en vivo")
    func currentGreen() async throws {
        let (today, _) = try await stripOfFirstCard(data())
        today.model.focusSeries(2, at: 0)
        await today.model.set(.reps(series: 2), text: "8", at: 0)
        let strip = try #require(today.model.activeCards[0].strip)
        let bar = try #require(strip.bars.last?.session)
        #expect(bar.done < 1)
        // Al editar, el objetivo sigue a la mejor serie (12): con 12·11·8 faltan 1 + 4.
        #expect(strip.status == .short(5))
    }
}

@MainActor
@Suite("Colores de reps reales (celdas)")
struct SeriesCellColorTests {
    @Test("reps en objetivo → AZUL (.done); reps por debajo → VERDE (.filled)")
    func states() async {
        let data = TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca")]),
            routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca"])],
            history: [Session(date: LocalDate(iso: "2024-01-08")!, routineID: "DIA1", completed: true,
                              logs: [ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 10, 8], weight: 60)])]
        )
        let history = await HistoryHarness.make(data)
        history.openFirstAndExpand()
        // El color de cada estado (azul el cumplido, verde el que se queda corto) lo pone la vista.
        #expect(history.model.cards[0].cells.map(\.state) == [.done, .done, .filled])
    }
}
