import Application
import Domain
import GymCoreTesting
import Testing
@testable import ViewModels

/// La actividad en vivo de la pantalla de bloqueo y la Dynamic Island (#142), con el doble del puerto. Lo
/// que se lee en ella está en `WorkoutActivityContentTests`.
@MainActor
@Suite("La actividad en vivo del entreno")
struct WorkoutActivityModelTests {
    /// El iPhone, con el tiempo de `clock`, que se mueve a mano.
    @MainActor
    private struct Phone {
        let harness: SyncHarness
        let clock: SettableClock
        let app: AppModel
        let today: TodayModel
        let rest: RestModel
        let publisher = RecordingRestPublisher()
        let activity: FakeWorkoutActivity
        let model: WorkoutActivityModel
        let lifecycle: AppLifecycle

        /// La app recién abierta (o despertada), con los datos sin cargar.
        init(_ data: TrainingData = PWATestDB.data, clock: SettableClock = SettableClock(SyncFixtures.today), activity: FakeWorkoutActivity = FakeWorkoutActivity()) {
            harness = SyncHarness(local: data, configured: false)
            let repository = harness.repository()
            let start = clock.moment
            let uptime: @MainActor () -> Duration = { clock.moment - start }
            self.clock = clock
            self.activity = activity
            rest = RestModel(clock: clock, publisher: publisher, now: uptime)
            app = AppModel(repository: repository, rest: rest)
            today = TodayModel(app: app, clock: clock)
            today.uptime = uptime
            model = WorkoutActivityModel(app: app, today: today, rest: rest, clock: clock, activity: activity)
            lifecycle = AppLifecycle(app: app, sync: SyncModel(repository: repository, app: app), today: today, activity: model)
        }

        /// Con el Día 1 empezado y la actividad a la vista.
        static func training() async -> Phone {
            let phone = Phone()
            await phone.app.start()
            phone.today.select("DIA1")
            await phone.today.start()
            await phone.model.refresh()
            return phone
        }

        /// Lo que tiene guardado, abierto otra vez después de que iOS cerrara la app.
        func relaunched() async throws -> Phone {
            Phone(try #require(await harness.savedLocally), clock: clock, activity: FakeWorkoutActivity(leftover: activity.shown))
        }
    }

    // MARK: - Empezar y terminar

    @Test("aparece al empezar, con el día y cuándo empezó, y sin ejercicio hasta abrir uno")
    func starting() async throws {
        let phone = Phone()
        await phone.app.start()
        await phone.model.refresh()
        #expect(phone.activity.glance == nil)
        phone.today.select("DIA1")
        await phone.today.start()
        let start = phone.clock.moment
        phone.clock.moment += .seconds(20)
        await phone.model.refresh()
        let glance = try #require(phone.activity.glance)
        #expect(glance.routineID == "DIA1")
        #expect(glance.times == WorkoutGlance.Times(workoutStartedAt: start, restStartedAt: nil))
        #expect(glance.exercise == nil)
    }

    @Test("se quita al terminar, en el iPhone")
    func finishing() async {
        let phone = await Phone.training()
        await phone.today.requestFinish()
        await phone.today.confirmFinish()
        await phone.model.refresh()
        #expect(phone.activity.glance == nil)
    }

    @Test("y al terminar en el reloj, con la app en segundo plano")
    func finishingOnWatch() async {
        let phone = await Phone.training()
        phone.activity.canCreate = false
        await phone.lifecycle.workoutFinishedOnWatch(on: SyncFixtures.today)
        #expect(phone.activity.glance == nil)
    }

    @Test("un entreno de otro día ya no está en curso: al volver a la app se quita")
    func anotherDay() async {
        let phone = await Phone.training()
        phone.clock.day = SyncFixtures.today.adding(days: 1)
        await phone.lifecycle.becameActive()
        #expect(phone.activity.glance == nil)
    }

    // MARK: - En segundo plano

    @Test("empezado en el reloj sin que iOS deje crearla en segundo plano, aparece al abrir la app")
    func startedOnWatchInBackground() async {
        let phone = Phone()
        phone.activity.canCreate = false
        let start = phone.clock.moment
        await phone.lifecycle.workoutStartedOnWatch(PhoneWorkoutStart(routine: "DIA1", day: SyncFixtures.today))
        #expect(phone.today.hasActiveWorkout)
        #expect(phone.activity.glance == nil)
        phone.activity.canCreate = true
        phone.clock.moment += .seconds(300)
        await phone.lifecycle.becameActive()
        #expect(phone.activity.glance?.times.workoutStartedAt == start)
        #expect(phone.activity.creations == 1)
    }

    @Test("si iOS deja, aparece al momento")
    func startedOnWatch() async {
        let phone = Phone()
        await phone.lifecycle.workoutStartedOnWatch(PhoneWorkoutStart(routine: "DIA1", day: SyncFixtures.today))
        #expect(phone.activity.glance?.routineID == "DIA1")
    }

    @Test("quitada por iOS a las 8 horas, vuelve al abrir la app; si sigue, es la misma")
    func removedBySystem() async {
        let phone = await Phone.training()
        await phone.lifecycle.becameActive()
        #expect(phone.activity.creations == 1)
        phone.activity.remove()
        await phone.lifecycle.becameActive()
        #expect(phone.activity.glance != nil)
        #expect(phone.activity.creations == 2)
    }

    // MARK: - Seguir al entreno

    @Test("cada cambio la pone al día solo: el ejercicio abierto, su peso, el descanso y terminar")
    func observing() async throws {
        let phone = Phone()
        phone.model.observe()
        await phone.app.start()
        phone.today.select("DIA1")
        await phone.today.start()
        try await expectSoon { phone.activity.glance != nil }
        let card = try #require(phone.today.activeCards.first)
        phone.today.toggleCard(card.exerciseID)
        try await expectSoon { phone.activity.glance?.exercise?.log.exerciseID == card.exerciseID }
        await phone.today.set(.weight, text: "72,5", at: 0)
        try await expectSoon { phone.activity.glance?.exercise?.log.weight == 72.5 }
        phone.rest.tap()
        try await expectSoon { phone.activity.glance?.times.restStartedAt == phone.clock.moment }
        phone.rest.receive(RestChange(startedAt: nil, changedAt: phone.clock.moment + .seconds(1)))
        try await expectSoon { phone.activity.glance?.times.restStartedAt == nil }
        await phone.today.requestFinish()
        await phone.today.confirmFinish()
        try await expectSoon { phone.activity.glance == nil }
        #expect(phone.activity.creations == 1)
    }

    // MARK: - El ejercicio del reloj (decisión del usuario, 2026-12-28)

    @Test("con todos cerrados, sale el ejercicio del reloj; el que se abre aquí después, manda, y al cerrarlo vuelve")
    func exerciseOnWatch() async throws {
        let phone = await Phone.training()
        let ids = phone.today.activeCards.map(\.exerciseID)
        func say(_ exercise: ExerciseID) async {
            await phone.lifecycle.exerciseChangedOnWatch(ExerciseOnWatch(exercise: exercise, day: SyncFixtures.today))
        }
        func shown() async -> ExerciseID? {
            await phone.model.refresh()
            return phone.activity.glance?.exercise?.log.exerciseID
        }
        try #require(ids.count > 1)
        await say(ids[1])
        #expect(await shown() == ids[1])
        #expect(phone.today.activeCards.allSatisfy { !$0.isOpen }, "No abre su tarjeta")
        phone.today.toggleCard(ids[0])
        #expect(await shown() == ids[0])
        await say(ids[1])
        #expect(await shown() == ids[0], "El reloj lo repite con cada descanso: no es un cambio")
        phone.today.toggleCard(ids[0])
        #expect(await shown() == ids[1])
        phone.today.toggleCard(ids[1])
        await say(ids[0])
        #expect(await shown() == ids[0], "Cambiar en el reloj manda sobre lo abierto antes aquí")
    }

    @Test("un ejercicio de otro día o que no está en el entreno no cambia nada")
    func unknownExerciseOnWatch() async throws {
        let phone = await Phone.training()
        let first = try #require(phone.today.activeCards.first).exerciseID
        await phone.lifecycle.exerciseChangedOnWatch(ExerciseOnWatch(exercise: first, day: SyncFixtures.today.adding(days: -1)))
        #expect(phone.activity.glance?.exercise == nil)
        await phone.lifecycle.exerciseChangedOnWatch(ExerciseOnWatch(exercise: "no_esta", day: SyncFixtures.today))
        #expect(phone.activity.glance?.exercise == nil)
    }

    /// Lo observado llega en otra vuelta del actor principal.
    private func expectSoon(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        for _ in 0..<500 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition(), sourceLocation: sourceLocation)
    }

    // MARK: - El botón

    @Test("«Descansar» y «Seguir», como la barra: también llega al reloj")
    func resting() async {
        let phone = await Phone.training()
        await phone.model.setResting(true)
        #expect(phone.rest.state == .resting(.zero))
        #expect(phone.activity.glance?.times.restStartedAt == phone.clock.moment)
        phone.clock.moment += .seconds(40)
        await phone.model.setResting(false)
        #expect(phone.rest.state == .idle)
        #expect(phone.activity.glance?.times.restStartedAt == nil)
        #expect(phone.publisher.changes.map(\.startedAt) == [phone.clock.moment - .seconds(40), nil])
    }

    @Test("el botón hace lo que dice aunque vaya por detrás: «Seguir» con el descanso ya acabado no empieza otro")
    func lateButton() async {
        let phone = await Phone.training()
        await phone.model.setResting(true)
        phone.clock.moment += .seconds(151)
        await phone.model.setResting(false)
        #expect(phone.rest.state == .idle)
        #expect(phone.publisher.changes.count == 1)
        #expect(phone.activity.glance?.times.restStartedAt == nil)
    }

    @Test("sin entreno en curso no empieza ningún descanso")
    func buttonWithoutWorkout() async {
        let phone = Phone()
        await phone.model.setResting(true)
        #expect(phone.rest.state == .idle)
        #expect(phone.activity.glance == nil)
    }

    // MARK: - Con la app cerrada por iOS

    @Test("la app arrancada por el botón sigue con los tiempos que había a la vista")
    func relaunchedByButton() async throws {
        let before = await Phone.training()
        let start = before.clock.moment
        before.clock.moment += .seconds(600)
        await before.model.setResting(true)
        before.clock.moment += .seconds(30)
        let phone = try await before.relaunched()
        phone.activity.canCreate = false
        await phone.model.setResting(false)
        #expect(phone.rest.state == .idle)
        #expect(phone.publisher.changes.map(\.startedAt) == [nil], "Lo para también en el reloj")
        #expect(phone.activity.glance?.times == WorkoutGlance.Times(workoutStartedAt: start, restStartedAt: nil))
    }

    @Test("abierta a mano, también, y el descanso ya pasado no vuelve")
    func relaunched() async throws {
        let before = await Phone.training()
        await before.model.setResting(true)
        before.clock.moment += .seconds(60)
        let phone = try await before.relaunched()
        await phone.app.start()
        await phone.model.refresh()
        #expect(phone.rest.state == .resting(.seconds(60)))
        #expect(phone.today.elapsed == .seconds(60))
        before.clock.moment += .seconds(100)
        let later = try await before.relaunched()
        await later.app.start()
        await later.model.refresh()
        #expect(later.rest.state == .idle)
        #expect(later.today.elapsed == .seconds(160))
    }

    @Test("mientras no se cargan los datos, la que hay se queda")
    func beforeLoading() async throws {
        let phone = try await Phone.training().relaunched()
        await phone.model.refresh()
        #expect(phone.activity.shown != nil)
        await phone.app.start()
        await phone.model.refresh()
        #expect(phone.activity.creations == 0)
        #expect(phone.activity.glance != nil)
    }

    @Test("la de un entreno de otro día no da sus tiempos al de hoy")
    func leftoverFromAnotherDay() async {
        let clock = SettableClock(SyncFixtures.today)
        let yesterday = ShownWorkoutActivity(date: SyncFixtures.today.adding(days: -1),
                                             times: WorkoutGlance.Times(workoutStartedAt: clock.moment - .seconds(80_000), restStartedAt: clock.moment))
        let phone = Phone(SyncFixtures.activeWorkout(actual: [10, 10, 8]), clock: clock, activity: FakeWorkoutActivity(leftover: yesterday))
        await phone.app.start()
        await phone.model.refresh()
        #expect(phone.activity.glance?.times == WorkoutGlance.Times(workoutStartedAt: nil, restStartedAt: nil))
        #expect(phone.rest.state == .idle)
    }
}
