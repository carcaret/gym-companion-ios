import Adapters
import AppleAdapters
import Application
import Domain
import Foundation
import HealthAdapters
import Presentation
import ViewModels
import WatchAdapters

/// Raíz de composición: el único sitio de la app que conoce los adaptadores concretos y los
/// conecta con los casos de uso. Las vistas y los ViewModels reciben lo que necesitan desde aquí.
@MainActor
struct CompositionRoot {
    let appVersion: AppVersion
    let repository: TrainingRepository
    let model: AppModel
    let sync: SyncModel
    /// Lo que dura el bocadillo de una gráfica (más con `-bocadillos-largos`).
    let bubbleDuration: Duration
    /// Lo que cambia con `-demo`: la muestra de las piezas y la pantalla en la que se abre.
    let demo: DemoEnvironment
    let navigation: NavigationModel
    let today: TodayModel
    let rest: RestModel
    /// La pantalla de bloqueo y la Dynamic Island (fuera de la demo).
    let activity: WorkoutActivityModel?
    let history: HistoryModel
    let progress: ProgressModel
    /// El del mes que toca, para la tarjeta de Progreso.
    let monthSummary: MonthSummaryModel
    let catalog: CatalogModel
    let settings: SettingsModel
    /// Lo de Salud que se sube a GitHub (fuera de la demo).
    let health: HealthModel?
    /// Lo que envía el reloj (fuera de la demo).
    private let watchPublisher: WatchConnectivityPublisher?
    private let clock: SystemClock

    init(bundle: Bundle = .main, demo: DemoEnvironment = DemoEnvironment()) {
        appVersion = AppVersion(
            marketing: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        )
        let clock = SystemClock()
        self.clock = clock
        self.demo = demo
        // El `db.json` y el `salud.json` van al mismo repo: sus subidas, de una en una.
        let uploads = GitHubUploadQueue()
        repository = TrainingRepository(
            store: demo.isDemo ? demo.store(today: clock.today()) : Self.store(),
            settings: demo.isDemo ? demo.settings() : Self.settings(),
            credentials: KeychainCredentialStore(),
            remote: GitHubTrainingDataSource(uploads: uploads),
            clock: clock,
            background: UIKitBackgroundActivity()
        )
        // Con `-demo` el reloj no recibe nada: los datos de ejemplo no son los del usuario.
        let watchPublisher = demo.isDemo ? nil : WatchConnectivityPublisher()
        self.watchPublisher = watchPublisher
        // El descanso es el mismo en el reloj (en la demo no: no hay reloj, ni nada que vibre).
        rest = RestModel(clock: clock, publisher: demo.isDemo ? nil : WatchConnectivityRestPublisher(),
                         alert: demo.isDemo ? nil : VibrationRestAlert())
        model = AppModel(repository: repository, watch: watchPublisher.map { WatchRelay(publisher: $0, clock: clock) }, rest: rest)
        sync = SyncModel(repository: repository, app: model, noticeDuration: demo.noticeDuration)
        bubbleDuration = demo.bubbleDuration
        navigation = NavigationModel()
        // Empezar el entreno abre el reloj para que lo mida (en la demo no: no hay reloj).
        today = TodayModel(app: model, clock: clock, watchLauncher: demo.isDemo ? nil : HealthKitWatchLauncher())
        // En la demo no: el entreno de mentira se quedaría en la pantalla de bloqueo.
        activity = demo.isDemo ? nil : WorkoutActivityModel(app: model, today: today, rest: rest, clock: clock, activity: LiveWorkoutActivity())
        // Borrar una sesión borra también su entreno de Fitness: lo busca el iPhone y lo borra el
        // reloj, que lo guardó (en la demo no: no toca Salud).
        history = HistoryModel(app: model, clock: clock, healthWorkouts: watchPublisher.map {
            WatchConnectivityWorkoutDeleter(finder: HealthKitWorkoutStore(), publisher: $0)
        })
        progress = ProgressModel(app: model, clock: clock)
        monthSummary = MonthSummaryModel(app: model, clock: clock)
        catalog = CatalogModel(app: model)
        // Lo de Salud va al `salud.json`, junto al `db.json` (en la demo no: no toca Salud ni GitHub).
        health = demo.isDemo ? nil : HealthModel(export: HealthExport(
            source: HealthKitSampleSource(), remote: GitHubHealthRecordStore(uploads: uploads), repository: repository, clock: clock
        ))
        settings = SettingsModel(sync: sync, repository: repository, version: appVersion, health: health)
    }

    /// La ficha de un ejercicio: un modelo por pantalla empujada.
    func exercise(_ exercise: ExerciseID, from routine: RoutineID?) -> ExerciseModel {
        ExerciseModel(exercise: exercise, from: routine, app: model, clock: clock)
    }

    /// Una sesión abierta: un modelo por pantalla empujada.
    func session(_ date: LocalDate) -> HistoryModel {
        let session = HistoryModel(app: model, clock: clock)
        session.open(date)
        return session
    }

    /// Todos los ejercicios: un modelo por pantalla empujada, que empieza sin filtro.
    func allExercises() -> AllExercisesModel {
        AllExercisesModel(app: model)
    }

    /// El resumen de un mes concreto.
    func monthSummary(of month: YearMonth) -> MonthSummaryModel {
        MonthSummaryModel(month: month, app: model, clock: clock)
    }

    /// Cada día cuyo entreno se ha terminado en el reloj; en la demo, ninguno.
    func finishedOnWatch() -> AsyncStream<LocalDate> {
        watchPublisher?.finishedOnWatch ?? AsyncStream { $0.finish() }
    }

    /// Cada entreno empezado en el reloj; en la demo, ninguno.
    func startedOnWatch() -> AsyncStream<PhoneWorkoutStart> {
        watchPublisher?.startedOnWatch ?? AsyncStream { $0.finish() }
    }

    /// Cada cambio del descanso hecho en el reloj; en la demo, ninguno.
    func restOnWatch() -> AsyncStream<RestChange> {
        watchPublisher?.restOnWatch ?? AsyncStream { $0.finish() }
    }

    /// Cada cambio del ejercicio en el que se está en el reloj; en la demo, ninguno.
    func exerciseOnWatch() -> AsyncStream<ExerciseOnWatch> {
        watchPublisher?.exerciseOnWatch ?? AsyncStream { $0.finish() }
    }

    /// Cada vez que vuelve la red.
    func reconnections() -> AsyncStream<Void> {
        ConnectivityMonitor.reconnections()
    }

    /// Application Support del iPhone; en el improbable caso de que no exista, la carpeta temporal
    /// (los datos no sobrevivirían, pero la app arranca).
    private static func store() -> any TrainingDataStore {
        (try? JSONFileTrainingDataStore.applicationSupport())
            ?? JSONFileTrainingDataStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("training-data.json"))
    }

    private static func settings() -> any SyncSettingsStore {
        (try? JSONFileSyncSettingsStore.applicationSupport())
            ?? JSONFileSyncSettingsStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("sync.json"))
    }
}
