import Application
import Domain

/// Lo que hace la app al arrancar, al volver a ella, al volver la red y al irse a segundo plano. La
/// `App` de SwiftUI solo lo llama.
@MainActor
public struct AppLifecycle {
    private let app: AppModel
    private let sync: SyncModel
    private let today: TodayModel
    /// Lo de Salud que se sube a GitHub; sin él (la demo), nada.
    private let health: HealthModel?
    /// La pantalla de bloqueo y la Dynamic Island; sin ella (la demo), nada.
    private let activity: WorkoutActivityModel?

    public init(app: AppModel, sync: SyncModel, today: TodayModel, health: HealthModel? = nil, activity: WorkoutActivityModel? = nil) {
        self.app = app
        self.sync = sync
        self.today = today
        self.health = health
        self.activity = activity
    }

    /// Carga los datos, sincroniza y sube lo de Salud si ha cambiado.
    public func launch() async {
        await app.start()
        await sync.synchronize()
        await health?.refresh()
    }

    /// Al volver a la app, lo que haría la PWA al recargar: subir lo pendiente o bajar lo que se
    /// haya cambiado en GitHub. Y poner al día Entrenar y el reloj (puede ser otro día), crear la
    /// actividad en vivo si iOS no dejó hacerlo en segundo plano o la quitó, y subir lo de Salud si ha
    /// cambiado. Sin datos cargados, nada.
    public func becameActive() async {
        today.refreshDay()
        guard app.data != nil else { return }
        app.refreshWatch()
        await activity?.refresh()
        await sync.synchronize()
        await health?.refresh()
    }

    /// El reloj ha terminado el entreno de `day`: se termina aquí también, sin preguntar. Puede
    /// llegar con la app recién despertada por el reloj, en segundo plano y sin la pantalla, así
    /// que carga los datos si aún no lo estaban.
    public func workoutFinishedOnWatch(on day: LocalDate) async {
        await app.start()
        guard app.data != nil else { return }
        await today.finishFromWatch(on: day)
        // Aquí y al empezar, antes de que iOS vuelva a dormir la app.
        await activity?.refresh()
    }

    /// El reloj ha empezado un entreno: se empieza aquí también. Como al terminar, puede llegar con
    /// la app recién despertada por el reloj, en segundo plano.
    public func workoutStartedOnWatch(_ request: PhoneWorkoutStart) async {
        await app.start()
        guard app.data != nil else { return }
        await today.startFromWatch(request)
        await activity?.refresh()
    }

    /// En qué ejercicio se está en el reloj, para la pantalla de bloqueo. También puede despertar la app.
    public func exerciseChangedOnWatch(_ exercise: ExerciseOnWatch) async {
        await app.start()
        today.followWatch(exercise)
        await activity?.refresh()
    }

    /// Las reps cambiadas en el reloj. También puede despertar la app.
    public func repsChangedOnWatch(_ change: RepsChange) async {
        await app.start()
        guard app.data != nil else { return }
        await today.changeRepsFromWatch(change)
        await activity?.refresh()
    }

    /// Al volver la red.
    public func reconnected() async {
        await sync.synchronize()
    }

    /// Al irse a segundo plano: lo tecleado se aplica y lo pendiente de subir sale ya
    /// (`beforeunload` en la PWA).
    public func wentToBackground() async {
        await today.commitTyping()
        await sync.flush()
    }
}
