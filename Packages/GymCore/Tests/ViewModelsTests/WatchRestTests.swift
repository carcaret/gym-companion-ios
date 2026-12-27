import Domain
import GymCoreTesting
import Testing
import ViewModels

// El descanso del reloj, compartido con el iPhone (#141).

@MainActor
@Suite("El descanso del reloj y el iPhone")
struct WatchRestTests {
    private let today = SyncFixtures.today

    private var snapshot: WatchSnapshot {
        WatchSnapshot(workout: WatchSnapshot.Workout(date: today, routineName: "Día 1", exercises: ["Press Banca", "Remo"].map {
            WatchSnapshot.Exercise(name: $0, weight: 60, series: 3, targetReps: 10, skipped: false, best: nil, last: nil)
        }))
    }

    /// Midiendo desde hace 10 minutos.
    private func recording() async -> WatchHarness {
        let watch = await WatchHarness.recording(snapshot, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        return watch
    }

    private func start(_ watch: WatchHarness) -> RestChange {
        RestChange(startedAt: watch.clock.moment, changedAt: watch.clock.moment)
    }

    @Test("cada toque sale hacia el iPhone, y dice que vibra el reloj")
    func publishes() async {
        let watch = await recording()
        let started = watch.clock.moment
        watch.model.tapRest()
        watch.advance(.seconds(30))
        watch.model.tapRest()
        #expect(watch.restPublisher.changes == [
            RestChange(startedAt: started, changedAt: started, watchAlerts: true),
            RestChange(startedAt: nil, changedAt: started + .seconds(30)),
        ])
    }

    @Test("lo empezado en el iPhone cuenta aquí, vibra aquí y se lo dice al iPhone una sola vez")
    func receivesStart() async {
        let watch = await recording()
        let change = start(watch)
        watch.advance(.seconds(2))
        watch.model.receiveRest(change)
        #expect(watch.model.time.rest == "0:02")
        #expect(watch.alert.scheduled == [.seconds(88)])
        #expect(watch.restPublisher.changes == [change.alertedByWatch()])
        watch.model.receiveRest(change)
        #expect(watch.restPublisher.changes.count == 1)
    }

    @Test("lo parado en el iPhone se para aquí, deja de mirar otro ejercicio y no vibra")
    func receivesStop() async {
        let watch = await recording()
        watch.model.tapRest()
        watch.model.turnCrown(to: 1)
        watch.advance(.seconds(2))
        watch.model.receiveRest(RestChange(startedAt: nil, changedAt: watch.clock.moment))
        #expect(watch.model.time.restPhase == .idle)
        #expect(watch.model.visibleExerciseIndex == 0)
        #expect(watch.alert.cancellations == 1)
        #expect(watch.restPublisher.changes.count == 1, "No se contesta a un parar")
    }

    @Test("lo que llega ya cumplido se ve, pero no vibra ni le quita la vibración al iPhone")
    func receivesOverdue() async {
        let watch = await recording()
        let change = start(watch)
        watch.advance(.seconds(100))
        watch.model.receiveRest(change)
        #expect(watch.model.time.restPhase == .overdue)
        #expect(watch.alert.scheduled.isEmpty)
        #expect(watch.restPublisher.changes.isEmpty)
    }

    @Test("sin medir no se hace cargo: vibra el iPhone")
    func notRecording() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(snapshot)
        watch.model.receiveRest(start(watch))
        #expect(watch.alert.scheduled.isEmpty)
        #expect(watch.restPublisher.changes.isEmpty)
    }

    @Test("si se empieza a medir a mitad del descanso del iPhone, sigue aquí por donde iba")
    func startsRecordingWhileResting() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(snapshot)
        watch.model.receiveRest(start(watch))
        watch.advance(.seconds(20))
        watch.recorder.elapsedTime = .zero
        await watch.model.start()
        #expect(watch.model.time.rest == "0:20")
        #expect(watch.alert.scheduled == [.seconds(70)])
        #expect(watch.restPublisher.changes.count == 1)
    }

    @Test("un descanso de hace rato, o ya parado, no aparece al empezar a medir")
    func startsRecordingLater() async {
        let old = WatchHarness(today: today)
        await old.model.receive(snapshot)
        old.model.receiveRest(start(old))
        old.advance(.seconds(200))
        await old.model.start()
        #expect(old.model.time.restPhase == .idle)

        let stopped = WatchHarness(today: today)
        await stopped.model.receive(snapshot)
        stopped.model.receiveRest(start(stopped))
        stopped.advance(.seconds(5))
        stopped.model.receiveRest(RestChange(startedAt: nil, changedAt: stopped.clock.moment))
        await stopped.model.start()
        #expect(stopped.model.time.restPhase == .idle)
        #expect(stopped.alert.scheduled.isEmpty)
    }

    @Test("terminar en el reloj acaba también el descanso del iPhone, aunque allí el entreno siga abierto")
    func finishing() async {
        let watch = await recording()
        watch.model.tapRest()
        watch.model.requestFinish()
        await watch.model.confirmFinish()
        #expect(watch.restPublisher.changes.count == 2)
        #expect(watch.restPublisher.changes.last?.startedAt == nil)
    }

    @Test("sin descanso en marcha, terminar no manda nada; ni lo terminado en el iPhone")
    func finishingWithoutRest() async {
        let watch = await recording()
        watch.model.requestFinish()
        await watch.model.confirmFinish()
        #expect(watch.restPublisher.changes.isEmpty)

        let other = await recording()
        other.model.tapRest()
        await other.model.receive(WatchSnapshot(workout: nil))
        #expect(other.restPublisher.changes.count == 1)
        #expect(other.alert.cancellations == 1)
    }

    // MARK: - Los dos a la vez

    /// El iPhone y el reloj, con lo que uno manda entregado al otro cuando lo dice el test.
    @MainActor
    private final class Pair {
        let watch: WatchHarness
        let phone: RestModel
        let phoneAlert = RecordingRestAlert()
        private let phonePublisher = RecordingRestPublisher()
        private var delivered = (phone: 0, watch: 0)

        init(watch: WatchHarness) {
            self.watch = watch
            let clock = watch.clock
            let start = clock.moment
            phone = RestModel(clock: clock, publisher: phonePublisher, alert: phoneAlert, now: { clock.moment - start })
        }

        /// Entrega lo pendiente hasta que no quede nada; devuelve cuántos mensajes han sido.
        func deliver() -> Int {
            var count = 0
            while count < 20 {
                if phonePublisher.changes.count > delivered.phone {
                    watch.model.receiveRest(phonePublisher.changes[delivered.phone])
                    delivered.phone += 1
                } else if watch.restPublisher.changes.count > delivered.watch {
                    phone.receive(watch.restPublisher.changes[delivered.watch])
                    delivered.watch += 1
                } else {
                    break
                }
                count += 1
            }
            return count
        }
    }

    @Test("tocar en los dos a la vez no deja un bucle de mensajes, acaban igual y solo vibra el reloj")
    func simultaneousTaps() async {
        let pair = Pair(watch: await recording())
        pair.phone.tap()
        pair.watch.advance(.milliseconds(200))
        pair.watch.model.tapRest()
        #expect(pair.deliver() == 2)
        pair.watch.advance(.seconds(10))
        #expect(pair.watch.model.time.rest == "0:10")
        #expect(pair.phone.state == .resting(.seconds(10)))
        #expect(pair.phoneAlert.cancellations == 1)
        #expect(pair.watch.alert.scheduled == [.seconds(90)])
    }

    @Test("al revés, el último en el iPhone: también vibra solo el reloj")
    func simultaneousTapsPhoneLast() async {
        let pair = Pair(watch: await recording())
        pair.watch.model.tapRest()
        pair.watch.advance(.milliseconds(200))
        pair.phone.tap()
        #expect(pair.deliver() == 3)
        #expect(pair.phoneAlert.cancellations == 1)
        #expect(pair.watch.alert.scheduled.count == 2)
        #expect(pair.phone.state == .resting(.zero))
        #expect(pair.watch.model.time.rest == "0:00")
    }

    @Test("fuera de alcance a mitad, cada uno sigue con el suyo; al volver, el siguiente toque los iguala")
    func outOfReach() async {
        let pair = Pair(watch: await recording())
        pair.phone.tap()
        _ = pair.deliver()
        pair.watch.advance(.seconds(30))
        #expect(pair.phone.state == .resting(.seconds(30)))
        #expect(pair.watch.model.time.rest == "0:30")
        pair.watch.model.tapRest()
        _ = pair.deliver()
        #expect(pair.phone.state == .idle)
    }
}
