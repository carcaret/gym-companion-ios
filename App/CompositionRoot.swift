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
    /// El aspecto de la app (otro con `-demo -aspecto`).
    let look: Look
    /// Si en vez de la app sale la muestra de las piezas (`-demo -piezas`).
    let showsComponents: Bool
    let navigation: NavigationModel
    let today: TodayModel
    let history: HistoryModel
    let charts: ChartsModel
    let progress: ProgressModel
    let catalog: CatalogModel
    let settings: SettingsModel
    /// Lo de Salud que se sube a GitHub (fuera de la demo).
    let health: HealthModel?
    /// Lo que envía el reloj (fuera de la demo).
    private let watchPublisher: WatchConnectivityPublisher?

    init(bundle: Bundle = .main, demo: DemoEnvironment = DemoEnvironment()) {
        appVersion = AppVersion(
            marketing: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        )
        let clock = SystemClock()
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
        model = AppModel(repository: repository, watch: watchPublisher.map { WatchRelay(publisher: $0, clock: clock) })
        sync = SyncModel(repository: repository, app: model, noticeDuration: demo.noticeDuration)
        bubbleDuration = demo.bubbleDuration
        look = demo.look
        showsComponents = demo.showsComponents
        navigation = NavigationModel()
        // Empezar el entreno abre el reloj para que lo mida (en la demo no: no hay reloj).
        today = TodayModel(app: model, clock: clock, watchLauncher: demo.isDemo ? nil : HealthKitWatchLauncher())
        // Borrar una sesión borra también su entreno de Fitness: lo busca el iPhone y lo borra el
        // reloj, que lo guardó (en la demo no: no toca Salud).
        history = HistoryModel(app: model, clock: clock, healthWorkouts: watchPublisher.map {
            WatchConnectivityWorkoutDeleter(finder: HealthKitWorkoutStore(), publisher: $0)
        })
        charts = ChartsModel(app: model, clock: clock)
        progress = ProgressModel(app: model, clock: clock)
        catalog = CatalogModel(app: model)
        // Lo de Salud va al `salud.json`, junto al `db.json` (en la demo no: no toca Salud ni GitHub).
        health = demo.isDemo ? nil : HealthModel(export: HealthExport(
            source: HealthKitSampleSource(), remote: GitHubHealthRecordStore(uploads: uploads), repository: repository, clock: clock
        ))
        settings = SettingsModel(sync: sync, repository: repository, version: appVersion, health: health)
    }

    /// Cada día cuyo entreno se ha terminado en el reloj; en la demo, ninguno.
    func finishedOnWatch() -> AsyncStream<LocalDate> {
        watchPublisher?.finishedOnWatch ?? AsyncStream { $0.finish() }
    }

    /// Cada entreno empezado en el reloj; en la demo, ninguno.
    func startedOnWatch() -> AsyncStream<PhoneWorkoutStart> {
        watchPublisher?.startedOnWatch ?? AsyncStream { $0.finish() }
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
