import Domain
import GymCoreTesting
import Testing
import ViewModels

/// El descanso del iPhone (#133, el estado; la barra es de #135; compartirlo con el reloj, #141). Las
/// reglas son las de `RestTimer` y `SharedRest`, con sus propios tests.
@MainActor
@Suite("Descanso en el iPhone")
struct RestModelTests {
    private let clock = SettableClock(SyncFixtures.today)

    /// Con el tiempo de `clock`, que se mueve a mano.
    private func makeModel(publisher: RecordingRestPublisher? = nil, alert: RecordingRestAlert? = nil) -> RestModel {
        let start = clock.moment
        return RestModel(clock: clock, publisher: publisher, alert: alert, now: { [clock] in .seconds(100) + (clock.moment - start) })
    }

    @Test("un toque lo empieza y otro lo para")
    func tap() {
        let model = makeModel()
        #expect(model.state == .idle)
        model.tap()
        clock.moment += .seconds(30)
        #expect(model.state == .resting(.seconds(30)))
        model.tap()
        #expect(model.state == .idle)
    }

    @Test("empezado hace un rato, también si ya estaba contando")
    func startElapsed() {
        let model = makeModel()
        model.start(elapsed: .seconds(95))
        #expect(model.state == .overdue(.seconds(95)))
        model.start()
        #expect(model.state == .resting(.zero))
    }

    @Test("lo que lleva: a cero, un tercio a los 30 s y lleno al cumplirse")
    func progress() {
        let model = makeModel()
        #expect(model.progress == 0)
        model.tap()
        clock.moment += .seconds(30)
        #expect(abs(model.progress - 1.0 / 3) < 0.0001)
        clock.moment += .seconds(60)
        #expect(model.progress == 1)
        clock.moment += .seconds(30)
        #expect(model.progress == 1)
        clock.moment += .seconds(30)
        #expect(model.progress == 0)
    }

    @Test("al terminar el entreno vuelve a cero")
    func reset() {
        let model = makeModel()
        model.tap()
        clock.moment += .seconds(95)
        #expect(model.state == .overdue(.seconds(95)))
        model.reset()
        #expect(model.state == .idle)
    }

    @Test("sin decirle la hora, cuenta con el reloj del sistema")
    func systemClock() {
        let model = RestModel(clock: clock)
        model.tap()
        #expect(model.state != .idle)
    }

    // MARK: - Compartido con el reloj

    @Test("cada toque sale hacia el reloj, con la hora en que empezó o sin ella")
    func publishes() {
        let publisher = RecordingRestPublisher()
        let model = makeModel(publisher: publisher)
        let started = clock.moment
        model.tap()
        clock.moment += .seconds(20)
        model.tap()
        #expect(publisher.changes == [
            RestChange(startedAt: started, changedAt: started),
            RestChange(startedAt: nil, changedAt: started + .seconds(20)),
        ])
    }

    @Test("lo empezado en el reloj cuenta aquí, sin contestarle")
    func receives() {
        let publisher = RecordingRestPublisher()
        let model = makeModel(publisher: publisher)
        model.receive(RestChange(startedAt: clock.moment, changedAt: clock.moment, watchAlerts: true))
        clock.moment += .seconds(45)
        #expect(model.state == .resting(.seconds(45)))
        model.receive(RestChange(startedAt: nil, changedAt: clock.moment))
        #expect(model.state == .idle)
        #expect(publisher.changes.isEmpty)
    }

    @Test("sin reloj entrenando vibra el iPhone, a 1:30; pararlo lo quita")
    func alertsHere() {
        let alert = RecordingRestAlert()
        let model = makeModel(alert: alert)
        model.tap()
        #expect(alert.scheduled == [.seconds(90)])
        model.tap()
        #expect(alert.cancellations == 1)
    }

    @Test("si el reloj dice que vibra él, el iPhone no, y el descanso sigue")
    func watchAlerts() throws {
        let alert = RecordingRestAlert()
        let publisher = RecordingRestPublisher()
        let model = makeModel(publisher: publisher, alert: alert)
        model.tap()
        clock.moment += .seconds(1)
        model.receive(try #require(publisher.changes.last).alertedByWatch())
        #expect(alert.cancellations == 1)
        #expect(alert.scheduled.count == 1)
        #expect(model.state == .resting(.seconds(1)))
        #expect(publisher.changes.count == 1)
    }

    @Test("lo empezado en el reloj no vibra aquí")
    func startedOnWatchDoesNotAlert() {
        let alert = RecordingRestAlert()
        let model = makeModel(alert: alert)
        model.receive(RestChange(startedAt: clock.moment, changedAt: clock.moment, watchAlerts: true))
        #expect(alert.scheduled.isEmpty)
    }

    @Test("lo que se ignora por viejo no toca la vibración")
    func ignoresLate() {
        let alert = RecordingRestAlert()
        let model = makeModel(alert: alert)
        let before = clock.moment
        clock.moment += .seconds(200)
        model.tap()
        model.receive(RestChange(startedAt: before, changedAt: before, watchAlerts: true))
        #expect(model.state == .resting(.zero))
        #expect(alert.cancellations == 0)
    }

    // MARK: - Terminar el entreno

    /// El iPhone con un entreno en curso y descansando.
    private func resting(_ publisher: RecordingRestPublisher, _ alert: RecordingRestAlert) async -> (RestModel, AppModel, TodayModel) {
        let harness = SyncHarness(local: PWATestDB.data, configured: false)
        let rest = makeModel(publisher: publisher, alert: alert)
        let app = AppModel(repository: harness.repository(), rest: rest)
        await app.start()
        let today = TodayModel(app: app, clock: clock)
        today.select("DIA1")
        await today.start()
        rest.tap()
        return (rest, app, today)
    }

    @Test("terminar el entreno acaba el descanso, también en el reloj, sin que haya pantalla")
    func finishing() async {
        let (publisher, alert) = (RecordingRestPublisher(), RecordingRestAlert())
        let (rest, _, today) = await resting(publisher, alert)
        await today.requestFinish()
        #expect(rest.state != .idle)
        await today.confirmFinish()
        #expect(rest.state == .idle)
        #expect(publisher.changes.count == 2)
        #expect(publisher.changes.last?.startedAt == nil)
        #expect(alert.cancellations == 1)
    }

    @Test("terminarlo en el reloj, también")
    func finishedOnWatch() async {
        let (rest, _, today) = await resting(RecordingRestPublisher(), RecordingRestAlert())
        await today.finishFromWatch(on: SyncFixtures.today)
        #expect(rest.state == .idle)
    }

    @Test("un cambio en el entreno en curso no toca el descanso")
    func editing() async {
        let (rest, _, today) = await resting(RecordingRestPublisher(), RecordingRestAlert())
        await today.toggleSkip(at: 0)
        #expect(rest.state != .idle)
    }

    @Test("borrar la sesión en curso también lo acaba")
    func deleting() async {
        let (rest, app, _) = await resting(RecordingRestPublisher(), RecordingRestAlert())
        var data = app.data!
        data.history.removeAll { $0.date == SyncFixtures.today }
        await app.update(data)
        #expect(rest.state == .idle)
    }

    @Test("sin descanso en marcha, terminar no manda nada")
    func finishingWithoutRest() async {
        let publisher = RecordingRestPublisher()
        let (rest, _, today) = await resting(publisher, RecordingRestAlert())
        rest.tap()
        await today.finishFromWatch(on: SyncFixtures.today)
        #expect(publisher.changes.count == 2)
    }
}
