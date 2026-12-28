import Application
import Domain
import GymCoreTesting
import Observation
import Presentation
import Synchronization
import Testing
import ViewModels

// La pantalla de Entrenar del rediseño (#134): el día que toca, sin elegir nada, lo que lleva y el botón
// de empezar o seguir. Con `PWATestDB`, lo último es el Día 2: toca el Día 3.

@MainActor
@Suite("Entrenar se abre en el día que toca")
struct TodayDueTests {
    @Test("el que toca, elegido y con «Te toca hoy»")
    func due() async throws {
        let today = await TodayHarness.make()
        let day = try #require(today.model.day)
        #expect(day.id == "DIA3")
        #expect(day.name == "Día 3")
        #expect(day.overline == "Te toca hoy")
        #expect(day.contents == "2 ejercicios · 6 series")
        #expect(today.model.dayOptions.map(\.isSelected) == [false, false, true])
    }

    @Test("mirando otro, cuándo se hizo por última vez; si nunca se ha hecho, nada")
    func other() async {
        let today = await TodayHarness.make()
        today.model.select("DIA1")
        #expect(today.model.day?.overline == "Último, el 8/1")
        #expect(today.model.dayOptions.map(\.isSelected) == [true, false, false])
        var data = PWATestDB.data
        data.history.removeAll { $0.routineID == "DIA1" }
        let never = await TodayHarness.make(data)
        never.model.select("DIA1")
        #expect(never.model.day?.overline == nil)
    }

    @Test("cada día lleva su color")
    func tint() async {
        let today = await TodayHarness.make()
        for (routine, tint) in [("DIA1", RoutineTint.day1), ("DIA2", .day2), ("DIA3", .day3)] {
            today.model.select(RoutineID(routine))
            #expect(today.model.day?.tint == tint)
        }
    }

    @Test("un día borrado mientras se miraba vuelve al que toca")
    func removed() async {
        let today = await TodayHarness.make()
        today.model.select("DIA1")
        var data = PWATestDB.data
        data.routines.removeFirst()
        await today.app.update(data)
        #expect(today.model.day?.id == "DIA3")
    }

    @Test("sin los datos cargados no enseña ningún día")
    func loading() async {
        let app = AppModel(repository: SyncHarness(local: PWATestDB.data, configured: false).repository())
        let model = TodayModel(app: app, clock: FixedClock(SyncFixtures.today))
        #expect(model.day == nil)
        await app.start()
        #expect(model.day?.id == "DIA3")
    }

    @Test("sin rutinas no hay día ni se puede empezar")
    func noRoutines() async {
        let today = await TodayHarness.make(TrainingData(routines: []))
        #expect(today.model.day == nil)
        await today.model.requestStart()
        #expect(!today.model.hasActiveWorkout)
    }

    @Test("una rutina sin ejercicios lo dice, y se puede empezar")
    func emptyRoutine() async {
        var data = PWATestDB.data
        data.routines.append(Routine(id: "VACIA", name: "Vacía"))
        let today = await TodayHarness.make(data)
        today.model.select("VACIA")
        #expect(today.model.day?.exercises.isEmpty == true)
        #expect(today.model.day?.contents == "Sin ejercicios")
        await today.model.requestStart()
        #expect(today.model.isWorkoutPresented)
        #expect(await today.savedToday?.routineID == "VACIA")
    }

    @Test("cada ejercicio con su grupo y su frase para VoiceOver")
    func exercise() async throws {
        let today = await TodayHarness.make()
        today.model.select("DIA1")
        let press = try #require(today.model.day?.exercises.first)
        #expect(press.exerciseID == "press_banca")
        #expect(press.group == .pecho)
        #expect(press.spoken == "Press Banca, 60 kilos, 10, 10, 8, faltan 2 repeticiones")
    }

    @Test("la lista ya lleva hecho el cambio pendiente de la semana, y su rutina lo avisa")
    func pendingSwap() async {
        var data = PWATestDB.data
        data.pendingSwaps["DIA1"] = PendingSwap(from: "curl_biceps", to: "sentadilla", weekStart: SyncFixtures.today.weekStart)
        let today = await TodayHarness.make(data)
        #expect(today.model.day?.pendingNote == nil, "Es de otro día")
        today.model.select("DIA1")
        #expect(today.model.day?.exercises.map(\.name) == ["Press Banca", "Sentadilla", "Ejercicio Sin Historial"])
        #expect(today.model.day?.pendingNote == "Próxima vez: Sentadilla en vez de Curl Bíceps")
        await today.model.requestStart()
        #expect(today.model.day?.pendingNote == nil, "Ya ha empezado")
    }

    @Test("un cambio pendiente de otra semana ni se avisa ni se aplica")
    func expiredSwap() async {
        var data = PWATestDB.data
        data.pendingSwaps["DIA1"] = PendingSwap(from: "curl_biceps", to: "sentadilla", weekStart: SyncFixtures.today.weekStart.adding(days: -7))
        let today = await TodayHarness.make(data)
        today.model.select("DIA1")
        #expect(today.model.day?.pendingNote == nil)
        #expect(today.model.day?.exercises[1].name == "Curl Bíceps")
    }
}

@MainActor
@Suite("Empezar o seguir desde Entrenar")
struct TodayStartOrResumeTests {
    @Test("empezar empieza el que se ve, sin haber elegido nada")
    func startsDue() async {
        let today = await TodayHarness.make()
        await today.model.requestStart()
        #expect(await today.savedToday?.routineID == "DIA3")
        #expect(today.model.isWorkoutPresented)
    }

    @Test("con el entreno de hoy terminado, el siguiente de la rotación, y empezar avisa")
    func finishedToday() async throws {
        let today = await TodayHarness.started(routine: "DIA3")
        await today.finish()
        #expect(today.model.day?.id == "DIA1")
        #expect(today.model.day?.overline == "Te toca hoy")
        await today.model.requestStart()
        #expect(today.model.replacePrompt?.title == "Ya has entrenado hoy (Full Body - Día 3)")
        #expect(!today.model.hasActiveWorkout)
    }

    @Test("terminar el entreno vuelve al que toca aunque antes se mirase otro")
    func finishForgetsTheChoice() async {
        let today = await TodayHarness.started(routine: "DIA3")
        today.model.leaveWorkout()
        today.model.select("DIA2")
        await today.model.requestStart()
        await today.finish()
        #expect(today.model.day?.id == "DIA1")
    }

    @Test("en curso, Entrenar está en su día; mirando otro, seguir lleva al que está en curso y no empieza nada")
    func resumeFromAnotherDay() async {
        let today = await TodayHarness.started(routine: "DIA2")
        today.model.leaveWorkout()
        #expect(today.model.day?.id == "DIA2")
        today.model.select("DIA1")
        #expect(today.model.day?.id == "DIA1")
        let before = today.app.data
        await today.model.requestStart()
        #expect(today.model.isWorkoutPresented)
        #expect(today.model.replacePrompt == nil)
        #expect(today.app.data == before)
        #expect(today.model.title == "Full Body - Día 2")
    }

    @Test("tocar otra vez la pestaña con un entreno en curso vuelve a su día sin terminarlo")
    func reselect() async {
        let today = await TodayHarness.started(routine: "DIA2")
        today.model.reselect()
        #expect(!today.model.isWorkoutPresented)
        #expect(today.model.hasActiveWorkout)
        #expect(today.model.day?.id == "DIA2")
        #expect(await today.savedToday?.completed == false)
        await today.model.requestStart()
        #expect(today.model.isWorkoutPresented)
    }
}

@MainActor
@Suite("Entrenar al cambiar de día")
struct TodayNewDayTests {
    /// Entrenar con un reloj que se puede adelantar.
    private func make(_ data: TrainingData = PWATestDB.data) async -> (model: TodayModel, clock: SettableClock) {
        let app = AppModel(repository: SyncHarness(local: data, configured: false).repository())
        await app.start()
        let clock = SettableClock(SyncFixtures.today)
        return (TodayModel(app: app, clock: clock), clock)
    }

    @Test("volver otro día vuelve al que toca y cierra la pregunta del anterior")
    func newDay() async {
        var data = PWATestDB.data
        data.startWorkout(routine: "DIA3", on: SyncFixtures.today)
        data.finishWorkout(on: SyncFixtures.today)
        let (model, clock) = await make(data)
        model.select("DIA2")
        await model.requestStart()
        #expect(model.replacePrompt != nil)
        clock.day = SyncFixtures.today.adding(days: 1)
        model.refreshDay()
        #expect(model.day?.id == "DIA1")
        #expect(model.replacePrompt == nil)
    }

    @Test("volver el mismo día deja el que se miraba")
    func sameDay() async {
        let (model, _) = await make()
        model.select("DIA2")
        model.refreshDay()
        #expect(model.day?.id == "DIA2")
    }

    @Test("el entreno sin terminar de ayer ya no está en curso, y toca su día otra vez")
    func unfinishedYesterday() async {
        let (model, clock) = await make()
        await model.start()
        #expect(model.isWorkoutPresented)
        clock.day = SyncFixtures.today.adding(days: 1)
        model.refreshDay()
        #expect(!model.hasActiveWorkout)
        #expect(model.day?.id == "DIA3")
    }

    /// El reloj no avisa: sin esto la pantalla seguiría pintada con el día anterior.
    @Test("la pantalla se repinta al cambiar de día")
    func repaints() async {
        let (model, clock) = await make()
        let changed = Mutex(false)
        withObservationTracking { _ = model.day } onChange: { changed.withLock { $0 = true } }
        model.refreshDay()
        #expect(!changed.withLock { $0 })
        clock.day = SyncFixtures.today.adding(days: 1)
        model.refreshDay()
        #expect(changed.withLock { $0 })
    }
}
