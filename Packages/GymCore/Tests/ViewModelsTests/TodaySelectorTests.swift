import Application
import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

// Port por comportamiento de los e2e del selector, la vista previa, la gestión de la rutina, el
// arranque y la precarga (Hoy). Mismo `describe` y nombre que en la PWA. Desde el rediseño (#134,
// 2026-12-27) el selector y la vista previa son una sola pantalla, que se abre en el día que toca: los
// tests que siguen comprobando algo lo miran ahí (`dayOptions`, `day`), y los de sus tarjetas
// desplegables, que ya no existen, están en `docs/pwa-tests-no-aplican.tsv`.

// tests/e2e/day-selector.spec.js
@MainActor
@Suite("Selector de rutinas (Hoy)")
struct DaySelectorTests {
    @Test("muestra 3 botones de día en la vista inicial")
    func threeDays() async {
        let today = await TodayHarness.make()
        #expect(today.model.stage == .selector)
        #expect(today.model.title == "Entrenar")
        #expect(today.model.dayOptions.map(\.name) == ["Día 1", "Día 2", "Día 3"])
    }

    @Test("seleccionar DIA2 muestra preview con ejercicios de DIA2")
    func previewDia2() async {
        let today = await TodayHarness.make()
        today.model.select("DIA2")
        #expect(today.model.day?.exercises.map(\.name) == ["Sentadilla"])
    }

    @Test("seleccionar DIA3 muestra preview con ejercicios de DIA3")
    func previewDia3() async {
        let today = await TodayHarness.make()
        today.model.select("DIA3")
        #expect(today.model.day?.exercises.map(\.name) == ["Press Banca", "Sentadilla"])
    }

    @Test("botón Volver desde DIA2 regresa al selector")
    func back() async {
        let today = await TodayHarness.make()
        today.model.select("DIA2")
        #expect(today.model.stage == .day("DIA2"))
        // Sin botón: tocar otra vez la pestaña vuelve al día que toca.
        today.model.reselect()
        #expect(today.model.stage == .selector)
        #expect(today.model.dayOptions.count == 3)
        #expect(today.model.day?.id == "DIA3")
    }

    @Test("iniciar desde DIA2 crea entry con type DIA2 en DB")
    func startDia2() async {
        let today = await TodayHarness.make()
        await today.start("DIA2")
        #expect(today.model.stage == .active)
        // El recuadro «Entreno en curso — …» de la PWA es ahora la propia pantalla del entreno, con
        // el nombre de la rutina de título (cambiado con la aprobación del usuario, 2026-10-27).
        #expect(today.model.title == "Full Body - Día 2")
        #expect(today.model.isWorkoutPresented)
        #expect(await today.savedToday?.routineID == "DIA2")
    }

    @Test("entreno iniciado desde DIA2 muestra ejercicios de DIA2")
    func activeDia2() async {
        let today = await TodayHarness.make()
        await today.start("DIA2")
        #expect(today.model.activeCards.map(\.title) == ["Sentadilla"])
    }
}

// tests/e2e/routine-preview-accordion.spec.js
@MainActor
@Suite("Rutina preview — cards expandibles (solo lectura)")
struct RoutinePreviewTests {
    private func exercises(_ routine: RoutineID = "DIA1") async throws -> [TodayModel.PlannedExercise] {
        let today = await TodayHarness.make()
        today.model.select(routine)
        return try #require(today.model.day).exercises
    }

    @Test("hay una card por ejercicio de la rutina")
    func onePerExercise() async throws {
        #expect(try await exercises().count == 3)
    }

    @Test("las cards muestran nombre y subtitle antes de expandir")
    func nameAndSubtitle() async throws {
        let first = try await exercises()[0]
        #expect(first.name == "Press Banca")
        #expect(first.weight != nil)
        #expect(!first.reps.isEmpty)
    }

    @Test("los param-value muestran los valores del último entreno (press_banca)")
    func pressValues() async throws {
        #expect(try await exercises()[0].weight == "60 kg")
    }

    @Test("las series-cell-static muestran las reps reales del último entreno")
    func pressReps() async throws {
        #expect(try await exercises()[0].reps == "10·10·8")
    }

    @Test("second exercise shows correct param values (curl_biceps)")
    func curlValues() async throws {
        #expect(try await exercises()[1].weight == "15 kg")
    }

    @Test("second exercise shows correct series values (curl_biceps)")
    func curlReps() async throws {
        #expect(try await exercises()[1].reps == "12·12·10")
    }

    // El color de cada serie es ahora la etiqueta del ejercicio, que dice cómo va respecto al objetivo.
    @Test("series con val >= expected tienen clase done (verde)")
    func done() async throws {
        let tag = try #require(try await exercises("DIA2")[0].tag)
        #expect(tag.text == "Sube")
        #expect(!tag.isBelowTarget)
    }

    @Test("series con val < expected tienen clase filled (azul)")
    func filled() async throws {
        let tag = try #require(try await exercises()[0].tag)
        #expect(tag.text == "+2 reps")
        #expect(tag.isBelowTarget)
    }

    @Test("series sin valor no tienen clase done ni filled")
    func empty() async throws {
        #expect(try await exercises()[2].tag == nil)
    }

    @Test("ejercicio sin historial de reps muestra — en las series")
    func dash() async throws {
        let exercise = try await exercises()[2]
        #expect(exercise.reps == "—·—·—")
        #expect(exercise.weight == nil)
    }

    @Test("la sección de series tiene label \"Reps por serie\"")
    func seriesLabel() {
        #expect(TodayText.seriesSectionLabel == "Reps por serie")
    }

    @Test("la sección de params tiene los labels correctos")
    func paramLabels() {
        #expect([TodayText.weightLabel, TodayText.seriesLabel, TodayText.targetRepsLabel] == ["Peso (kg)", "Series", "Reps obj."])
    }

    @Test("DIA2 muestra sus propios ejercicios con valores correctos")
    func dia2() async throws {
        let exercises = try await exercises("DIA2")
        #expect(exercises.map(\.name) == ["Sentadilla"])
        #expect(exercises[0].weight == "100 kg")
        #expect(exercises[0].reps == "8·8·8")
    }
}

// tests/e2e/routine.spec.js
@MainActor
@Suite("Gestion de rutina")
struct RoutineManagementTests {
    @Test("añadir ejercicio existente a rutina se guarda en DB")
    func addExisting() async throws {
        let today = await TodayHarness.make()
        await today.start()
        let before = try #require(await today.saved?.routines[0].exerciseIDs.count)
        today.model.openAddPicker()
        let first = try #require(today.model.picker?.exercises.first)
        await today.model.choose(first.id)
        #expect(await today.saved?.routines[0].exerciseIDs.count == before + 1)
    }

    @Test("crear ejercicio nuevo se guarda en DB y rutina")
    func create() async throws {
        let today = await TodayHarness.make()
        await today.start()
        let before = try #require(await today.saved?.routines[0].exerciseIDs.count)
        today.model.openAddPicker()
        today.model.isCreatePresented = true
        today.model.createName = "Press Arnold"
        await today.model.createExercise()
        let saved = try #require(await today.saved)
        #expect(saved.routines[0].exerciseIDs.count == before + 1)
        #expect(saved.catalog["press_arnold"] != nil)
    }

    // Propio de la app (2026-10-27): con algo buscado que no existe, una fila lo crea de un toque,
    // sin alerta (con el teclado abierto, la alerta se perdía al cerrarse la búsqueda; probado en
    // el iPhone).
    @Test("lo buscado que no existe se crea de un toque, sin alerta, y entra en el entreno y la rutina")
    func createFromSearch() async throws {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        #expect(today.model.picker?.searchCreateLabel == nil, "Sin búsqueda, la fila de siempre")
        #expect(today.model.picker?.offersNewExercise == true)
        today.model.pickerQuery = "  Press Arnold "
        #expect(today.model.picker?.searchCreateLabel == "Crear «Press Arnold»")
        #expect(today.model.picker?.offersNewExercise == false)
        await today.model.createFromSearch()
        #expect(today.model.picker == nil)
        #expect(!today.model.isCreatePresented)
        let saved = try #require(await today.saved)
        #expect(saved.catalog["press_arnold"]?.name == "Press Arnold")
        #expect(saved.routines[0].exerciseIDs.last == "press_arnold")
        #expect(saved.history.session(on: today.today)?.logs.last?.exerciseID == "press_arnold")
    }

    @Test("si lo buscado ya existe, no se ofrece crearlo")
    func searchExisting() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.pickerQuery = "press banca"
        #expect(today.model.picker?.searchCreateLabel == nil)
        #expect(today.model.picker?.offersNewExercise == false)
    }

    @Test("crear ejercicio con nombre duplicado muestra warning y modal sigue abierto")
    func duplicate() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.isCreatePresented = true
        today.model.createName = "Press Banca"
        await today.model.createExercise()
        // Cambiado con la aprobación del usuario (2026-10-27): el aviso va en el mensaje de la
        // alerta, que se vuelve a abrir (un aviso quedaba debajo de ella).
        #expect(today.model.createMessage == TodayText.alreadyExists)
        #expect(today.app.notice == nil)
        #expect(today.model.isCreatePresented)
        #expect(today.model.createName == "Press Banca")
    }

    @Test("crear ejercicio nuevo cierra el modal tras éxito")
    func createCloses() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.isCreatePresented = true
        today.model.createName = "Ejercicio Único XYZ"
        await today.model.createExercise()
        #expect(!today.model.isCreatePresented)
        #expect(today.model.picker == nil)
    }

    @Test("buscar ejercicio en modal filtra correctamente")
    func search() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.pickerQuery = "sentad"
        #expect((today.model.picker?.exercises.count ?? 0) >= 1)
        #expect(today.model.picker?.exercises.allSatisfy { $0.name.searchFolded.contains("sentad") } == true)
    }

    @Test("añadir ejercicio durante entreno activo aparece como card")
    func addCard() async throws {
        let today = await TodayHarness.make()
        await today.start()
        let before = today.model.activeCards.count
        today.model.openAddPicker()
        let first = try #require(today.model.picker?.exercises.first)
        await today.model.choose(first.id)
        #expect(today.model.activeCards.count == before + 1)
    }

    @Test("crear ejercicio nuevo a mitad de entreno aparece como card y en logs")
    func createMidWorkout() async throws {
        let today = await TodayHarness.make()
        await today.start()
        let before = today.model.activeCards.count
        today.model.openAddPicker()
        today.model.isCreatePresented = true
        today.model.createName = "Ejercicio Mid Entreno"
        await today.model.createExercise()
        #expect(today.model.activeCards.count == before + 1)
        let saved = try #require(await today.saved)
        #expect(saved.routines[0].exerciseIDs.contains("ejercicio_mid_entreno"))
        #expect(saved.catalog["ejercicio_mid_entreno"] != nil)
        let last = try #require(saved.history.session(on: today.today)?.logs.last)
        #expect(last.exerciseID == "ejercicio_mid_entreno")
        #expect(last.actualReps.allSatisfy { $0 != nil })
    }

    @Test("crear ejercicio nuevo a mitad de entreno NO desaparece de la lista al re-abrir")
    func createdIsCard() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.isCreatePresented = true
        today.model.createName = "Hammer Curl Unicornio"
        await today.model.createExercise()
        #expect(today.model.activeCards.contains { $0.title == "Hammer Curl Unicornio" })
    }
}

// tests/e2e/session.spec.js: el arranque sin sistema de sesiones.
@MainActor
@Suite("Arranque sin sistema de sesiones")
struct StartupTests {
    @Test("con DB en localStorage → app arranca directamente")
    func withData() async {
        let today = await TodayHarness.make()
        #expect(today.app.data == PWATestDB.data)
        #expect(today.model.stage == .selector)
    }

    // La app no lleva un db.json dentro (decisión de #6): sin datos arranca con las tres rutinas
    // vacías, que es lo que la PWA hacía si tampoco tenía su db.json.
    @Test("sin DB en localStorage → arranca con db.json por defecto")
    func withoutData() async {
        let harness = SyncHarness(local: nil, configured: false)
        let app = AppModel(repository: harness.repository())
        await app.start()
        #expect(app.data == TrainingData())
        #expect(app.loadError == nil)
    }

    // No hay datos de sesión que ignorar: la app nunca tuvo login. Lo que queda es que unos datos
    // con solo lo mínimo (sin historial) arrancan bien.
    @Test("gym_companion_session ignorado si existe (dato legado)")
    func legacySession() async {
        let data = TrainingData(catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca")]),
                                routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca"])])
        let today = await TodayHarness.make(data)
        #expect(today.app.data == data)
        #expect(today.model.dayOptions.count == 1)
    }

    @Test("no hay botón de logout ni pantalla de login")
    func noLogin() async {
        // La app no tiene ningún modelo de acceso: arranca directamente en Entrenar.
        let today = await TodayHarness.make()
        #expect(today.model.title == "Entrenar")
    }
}

// tests/e2e/best-recent-preload.spec.js
@MainActor
@Suite("Precarga \"mejor de las últimas 4\" al iniciar entreno")
struct BestRecentPreloadTests {
    /// Dos sesiones de DIA1: la antigua con más volumen y la reciente con menos.
    private func data() -> TrainingData {
        let today = SyncFixtures.today
        return TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca"), Exercise(id: "curl_biceps", name: "Curl Bíceps")]),
            routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca"]),
                       Routine(id: "DIA2", name: "Full Body - Día 2"), Routine(id: "DIA3", name: "Full Body - Día 3")],
            history: [
                Session(date: today.adding(days: -30), routineID: "DIA1", completed: true, logs: [
                    ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 12, actualReps: [12, 12, 12], weight: 50),
                    ExerciseLog(exerciseID: "curl_biceps", series: 3, targetReps: 10, actualReps: [10, 10, 10], weight: 20),
                ]),
                Session(date: today.adding(days: -7), routineID: "DIA1", completed: true, logs: [
                    ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 12, actualReps: [10, 10, 10], weight: 50),
                    ExerciseLog(exerciseID: "curl_biceps", series: 3, targetReps: 10, actualReps: [8, 8, 8], weight: 12),
                ]),
            ]
        )
    }

    @Test("iniciar DIA1 precarga los valores de la sesión con mayor volumen, no los de la más reciente")
    func start() async throws {
        let today = await TodayHarness.make(data())
        await today.start()
        let log = try #require(await today.savedToday?.logs.first { $0.exerciseID == "press_banca" })
        #expect(log.weight == 50)
        #expect(log.series == 3)
        #expect(log.targetReps == 12)
        #expect(log.actualReps == [12, 12, 12])
    }

    @Test("añadir ejercicio mid-entreno precarga los valores de la sesión con mayor volumen (no los de la más reciente)")
    func addMidWorkout() async throws {
        let today = await TodayHarness.make(data())
        await today.start()
        today.model.openAddPicker()
        await today.model.choose("curl_biceps")
        let log = try #require(await today.savedToday?.logs.first { $0.exerciseID == "curl_biceps" })
        #expect(log.weight == 20)
        #expect(log.actualReps == [10, 10, 10])
    }
}

// Propio de la app (repaso de la HIG, 2026-10-28): crear un ejercicio sin nada buscado es una
// pantalla con el nombre y el grupo, como el editor del catálogo, y no una alerta con un campo.
@MainActor
@Suite("Crear un ejercicio desde el selector")
struct CreateExerciseScreenTests {
    @Test("el ejercicio nuevo entra en el catálogo con el grupo elegido")
    func withGroup() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.openCreate()
        today.model.createName = "Press Arnold"
        today.model.createGroup = .hombros
        await today.model.createExercise()
        #expect(today.app.data?.catalog[ExerciseID(ExerciseID.slug(from: "Press Arnold"))]?.group == .hombros)
    }

    @Test("al abrirla, nombre y grupo vacíos")
    func startsEmpty() async {
        let today = await TodayHarness.make()
        await today.start()
        today.model.openAddPicker()
        today.model.openCreate()
        today.model.createName = "Algo"
        today.model.createGroup = .pecho
        today.model.isCreatePresented = false
        today.model.openCreate()
        #expect(today.model.createName.isEmpty)
        #expect(today.model.createGroup == nil)
    }
}
