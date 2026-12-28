import Application
import Domain
import Observation

/// La actividad en vivo del entreno, en la pantalla de bloqueo y en la Dynamic Island (#142): aparece al
/// empezarlo, sigue al ejercicio en el que se está (en el iPhone o en el reloj) y al descanso, y se quita al terminarlo, se termine
/// donde se termine. Lo que enseña está en `WorkoutGlance`, y cómo se lee, en `WorkoutActivityContent`.
@MainActor
public final class WorkoutActivityModel {
    private let app: AppModel
    private let today: TodayModel
    private let rest: RestModel
    private let clock: any Clock
    private let activity: any WorkoutActivity
    /// La última puesta al día: van de una en una, para no crear dos actividades a la vez.
    private var lastRefresh: Task<Void, Never>?
    private var hasRecovered = false

    public init(app: AppModel, today: TodayModel, rest: RestModel, clock: any Clock, activity: any WorkoutActivity) {
        self.app = app
        self.today = today
        self.rest = rest
        self.clock = clock
        self.activity = activity
    }

    private var glance: WorkoutGlance? {
        let times = WorkoutGlance.Times(workoutStartedAt: today.elapsed.map { clock.now() - $0 }, restStartedAt: rest.startedAt)
        return today.data.workoutGlance(on: today.today, exercise: today.exerciseInProgress, times: times)
    }

    /// Desde ahora, pone al día la actividad con cada cambio del entreno o del descanso, también sin
    /// pantalla. (`Observations` haría lo mismo, pero el compilador de Swift 6.3.3 se cae con él aquí.)
    public func observe() {
        withObservationTracking { _ = glance } onChange: { [weak self] in
            // Avisa una sola vez y antes de que cambie: en la siguiente vuelta ya ha cambiado.
            Task { @MainActor in
                self?.observe()
                await self?.refresh()
            }
        }
    }

    /// La pone al día, o la crea si falta. Sin los datos cargados no se toca: puede haber un entreno en curso.
    public func refresh() async {
        let task = Task { [lastRefresh] in
            await lastRefresh?.value
            guard app.data != nil else { return }
            recover()
            await activity.show(glance)
        }
        lastRefresh = task
        await task.value
    }

    /// «Descansar» (`true`) o «Seguir» en la pantalla de bloqueo, como un toque en la barra de descanso.
    /// Hace lo que dice el botón, que puede ir por detrás: si ya es así, no cambia nada. iOS puede haber
    /// arrancado la app solo para esto.
    public func setResting(_ resting: Bool) async {
        await app.start()
        recover()
        if today.hasActiveWorkout, resting != (rest.state != .idle) { rest.tap() }
        await refresh()
    }

    /// Si iOS cerró la app a mitad del entreno, la actividad sigue a la vista con los dos tiempos: se
    /// siguen contando, una sola vez y con los datos ya cargados.
    private func recover() {
        guard app.data != nil, !hasRecovered else { return }
        hasRecovered = true
        guard let shown = activity.shown, shown.date == today.activeSession?.date else { return }
        if let start = shown.times.workoutStartedAt { today.recoverStart(elapsed: clock.now() - start) }
        // Como si llegara del reloj: lo que se haya tocado después manda, y lo ya pasado se ignora.
        if let start = shown.times.restStartedAt { rest.receive(RestChange(startedAt: start, changedAt: start)) }
    }
}
