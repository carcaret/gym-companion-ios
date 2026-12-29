import Domain
import GymCoreTesting
import ViewModels

/// La pantalla del reloj con los dobles de la sesión de Salud, de la vibración y del iPhone.
@MainActor
struct WatchHarness {
    let model: WatchModel
    let recorder = FakeWorkoutRecorder()
    let alert = RecordingRestAlert()
    let phone = RecordingPhoneWorkoutFinisher()
    let phoneStarter = RecordingPhoneWorkoutStarter()
    let restPublisher = RecordingRestPublisher()
    let exercisePublisher = RecordingExercisePublisher()
    let repsPublisher = RecordingRepsPublisher()
    let clock: SettableClock

    init(today: LocalDate) {
        clock = SettableClock(today)
        model = WatchModel(clock: clock, recorder: recorder, restAlert: alert, phone: phone, phoneStarter: phoneStarter,
                           restPublisher: restPublisher, exercisePublisher: exercisePublisher, repsPublisher: repsPublisher)
    }

    /// Pasa el tiempo: el del entreno y la hora.
    func advance(_ duration: Duration) {
        recorder.elapsedTime += duration
        clock.moment += duration
    }

    /// Con el entreno recibido y empezado a medir.
    static func recording(_ snapshot: WatchSnapshot, today: LocalDate) async -> WatchHarness {
        let watch = WatchHarness(today: today)
        await watch.model.receive(snapshot)
        await watch.model.start()
        return watch
    }
}
