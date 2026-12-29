import Domain

/// Los datos del usuario: los guarda en local al momento y los sincroniza con el `db.json` de
/// GitHub con la misma política que la PWA (`src/store.js`, tests de `sync-canonicos.spec.js`):
///
/// - Lo local manda. Cada cambio se guarda y queda "pendiente de subir"; se sube pasado un
///   momento (`uploadDelay`), juntando los cambios seguidos. Con un entreno en curso no se sube
///   nada hasta terminarlo (`saveAndUpload`).
/// - Al arrancar o volver a la app (`synchronize`): si hay algo pendiente, se sube; si no, y no
///   hay entreno en curso, lo remoto distinto sustituye a lo local (alguien editó `db.json`).
/// - Solo se sube encima de la versión de GitHub que se conoce (el `sha`, guardado en `sync.json`).
///   Subir encima de otra es un conflicto, salvo que la subiera este iPhone sin que volviera la
///   respuesta (cada versión se apunta antes de enviarla), y sin versión conocida se mira antes qué
///   hay: sin fichero se crea, con lo mismo no se sube nada y con otra cosa también es un conflicto.
///   Con un conflicto abierto (que también se guarda) no se sube nada hasta que el usuario elige qué versión se queda
///   (`keepLocal` o `download`). (Revisión del 2026-12-05: el `sha` vivía solo en memoria, como en
///   la PWA; sin él se pedía el actual y se subía encima, y tras reiniciar o configurar se pisaba
///   lo de GitHub.)
///
/// Mejoras sobre la PWA: las subidas van de una en una (dos a la vez daban un falso conflicto)
/// y un cambio hecho mientras se sube sigue pendiente.
public actor TrainingRepository {
    /// Un cambio sin datos de verdad: lo guardado no se pudo leer y no se pisa.
    public struct NotLoaded: Error {}

    /// Dónde está el `db.json` y con qué token se entra.
    public typealias Target = (location: SyncLocation, token: String)

    private let store: any TrainingDataStore
    private let settingsStore: any SyncSettingsStore
    private let credentials: any CredentialStore
    private let remote: any RemoteTrainingDataSource
    private let clock: any Clock
    private let background: any BackgroundActivity
    private let uploadDelay: Duration
    private let sleep: @Sendable (Duration) async throws -> Void

    public private(set) var data = TrainingData()
    public private(set) var status = SyncStatus(state: .disabled)
    /// Lo que se guarda en `sync.json`: dónde, si hay algo pendiente, la versión conocida y el conflicto.
    private var settings = SyncSettings()
    private var token: String?
    /// Cuenta los cambios, para saber si lo subido es lo último.
    private var revision = 0
    /// `data` son datos de verdad: arrancó leyéndolos o se bajaron de GitHub. Si lo guardado no
    /// se pudo leer, `data` está vacío y no se sincroniza ni se guarda nada encima (revisión del
    /// 2026-10-27: se subía el vacío a GitHub y la recuperación bajaba ese vacío).
    private var isLoaded = false

    private var dataWrites = SerialWrites()
    private var settingsWrites = SerialWrites()
    private var scheduledUpload: Task<Void, Never>?
    private var runningUpload: Task<UploadResult, Never>?

    /// Para un solo oyente (el ViewModel de la sincronización).
    public nonisolated let events: AsyncStream<SyncEvent>
    private let continuation: AsyncStream<SyncEvent>.Continuation

    public init(
        store: any TrainingDataStore, settings: any SyncSettingsStore, credentials: any CredentialStore,
        remote: any RemoteTrainingDataSource, clock: any Clock, background: any BackgroundActivity,
        uploadDelay: Duration = .milliseconds(500),
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.store = store
        settingsStore = settings
        self.credentials = credentials
        self.remote = remote
        self.clock = clock
        self.background = background
        self.uploadDelay = uploadDelay
        self.sleep = sleep
        (events, continuation) = AsyncStream.makeStream()
    }

    // MARK: - Arranque

    /// Los datos guardados; la primera vez, los de GitHub si está configurado, o los iniciales.
    /// Lanza si lo guardado no se puede leer (no hay que machacarlo).
    public func start() async throws -> TrainingData {
        settings = try await settingsStore.load()
        token = try? await credentials.token()
        refreshStatus()
        data = try await StartUp(store: store, initialData: { await self.remoteInitialData() }).run()
        isLoaded = true
        return data
    }

    private func remoteInitialData() async -> TrainingData? {
        guard let target, let snapshot = try? await remote.fetch(target.location, token: target.token) else { return nil }
        await remember(snapshot.version)
        return snapshot.data
    }

    /// Al arrancar, al volver a la app o al volver la red: sube lo pendiente o, si no hay nada
    /// pendiente, aplica lo remoto si es distinto. Con un conflicto abierto o un entreno en curso
    /// no hace nada.
    public func synchronize() async -> SyncOutcome {
        guard isLoaded, target != nil, !settings.hasConflict else { return .nothing }
        if settings.hasPendingUpload {
            guard !isWorkoutActive else { return .nothing }
            return await upload() == .uploaded ? .uploaded : .failed
        }
        return await pullIfClean().map { .remoteApplied($0) } ?? .nothing
    }

    /// `pullFromGitHubIfClean`: lo remoto sustituye a lo local solo si no hay nada pendiente ni
    /// entreno en curso, antes y después de preguntar (el usuario puede editar mientras tanto).
    private func pullIfClean() async -> TrainingData? {
        guard let target, isClean else { return nil }
        let before = revision
        guard let snapshot = try? await remote.fetch(target.location, token: target.token) else { return nil }
        guard isClean, !settings.hasConflict, revision == before else { return nil }
        guard snapshot.data != data else {
            // Lo mismo: ya se sabe sobre qué versión subir, y está al día.
            await remember(snapshot.version)
            return nil
        }
        await apply(snapshot)
        return data
    }

    private var isClean: Bool { !settings.hasPendingUpload && !isWorkoutActive }

    // MARK: - Cambios

    /// Guarda un cambio y deja programada la subida (salvo con un entreno en curso).
    public func update(_ newData: TrainingData) async throws {
        try await saveLocally(newData)
        guard !isWorkoutActive, target != nil else { return }
        scheduleUpload()
    }

    /// Guarda un cambio y lo sube ya (al terminar un entreno). Con `keepAlive`, la subida pide
    /// tiempo al sistema: el entreno terminado en el reloj puede llegar con la app en segundo plano.
    @discardableResult
    public func saveAndUpload(_ newData: TrainingData, keepAlive: Bool = false) async throws -> UploadResult {
        try await saveLocally(newData)
        cancelScheduledUpload()
        guard keepAlive else { return await upload() }
        let uploading = Task { await upload() }
        await background.run { _ = await uploading.value }
        return await uploading.value
    }

    private func saveLocally(_ newData: TrainingData) async throws {
        guard isLoaded else { throw NotLoaded() }
        data = newData
        revision += 1
        if !settings.hasPendingUpload {
            settings.hasPendingUpload = true
            try await writeSettings()
        }
        try await writeData()
        refreshStatus()
    }

    private func scheduleUpload() {
        scheduledUpload?.cancel()
        scheduledUpload = Task { [uploadDelay, sleep] in
            do { try await sleep(uploadDelay) } catch { return }
            await self.runScheduledUpload()
        }
    }

    private func runScheduledUpload() async {
        guard !Task.isCancelled else { return }
        scheduledUpload = nil
        if await upload() == .uploaded { continuation.yield(.autoSaved) }
    }

    private func cancelScheduledUpload() {
        scheduledUpload?.cancel()
        scheduledUpload = nil
    }

    /// Al pasar a segundo plano: la subida programada sale ya, con tiempo pedido al sistema.
    public func flush() async {
        guard scheduledUpload != nil else { return }
        cancelScheduledUpload()
        await background.run { [self] in _ = await upload() }
    }

    // MARK: - Subir

    /// Conflicto → «Usar los de este iPhone»: se pregunta la versión actual y se sube encima. Si
    /// vuelve a chocar con la versión recién leída, no es de versión (una rama protegida): sigue el
    /// conflicto y lo del iPhone se queda.
    public func keepLocal() async -> UploadResult {
        guard let target else { return .notConfigured }
        do {
            await remember(try await remote.fetch(target.location, token: target.token).version)
        } catch .notFound {
            // Ya no hay fichero: se crea.
            await remember(nil)
        } catch {
            return UploadResult(error)
        }
        settings.hasConflict = false
        settings.hasPendingUpload = true
        await saveSettings()
        return await upload(overwriting: true)
    }

    /// `saveDBToGitHub`, de una en una. `overwriting`: subir encima de lo que haya aunque no se
    /// conozca su versión (solo «Usar los de este iPhone», que lo acaba de mirar).
    private func upload(overwriting: Bool = false) async -> UploadResult {
        let previous = runningUpload
        let task = Task {
            _ = await previous?.value
            return await self.performUpload(overwriting: overwriting)
        }
        runningUpload = task
        let result = await task.value
        if runningUpload == task { runningUpload = nil }
        return result
    }

    private func performUpload(overwriting: Bool) async -> UploadResult {
        guard let target else { return .notConfigured }
        guard !settings.hasConflict else { return .conflict }
        guard isLoaded else { return .failed }
        // Lo subió una subida anterior que esperaba en la cola.
        guard settings.hasPendingUpload else { return .uploaded }
        refreshStatus()
        do {
            if settings.version == nil, !overwriting, try await isSettledByComparing(with: target) { return .uploaded }
            let snapshot = data
            let snapshotRevision = revision
            settings.confirm(try await push(snapshot, to: target))
            if revision == snapshotRevision { settings.hasPendingUpload = false }
            await saveSettings()
            refreshStatus()
            return .uploaded
        } catch {
            if error == .conflict { await openConflict() }
            return UploadResult(error)
        }
    }

    /// Sin versión conocida no se sube encima de nada sin mirar qué hay (Canónico M, cambiado en la
    /// revisión del 2026-12-05). `true` si GitHub ya tiene lo mismo: no hay nada que subir. Si tiene
    /// otra cosa que no subió este iPhone, lanza el conflicto: elige el usuario.
    private func isSettledByComparing(with target: Target) async throws(RemoteError) -> Bool {
        let compared = data
        let comparedRevision = revision
        let snapshot: RemoteSnapshot
        do {
            snapshot = try await remote.fetch(target.location, token: target.token)
        } catch .notFound {
            // El fichero aún no existe: se crea.
            return false
        }
        let isOwn = settings.isOwn(snapshot.version)
        await remember(snapshot.version)
        guard isOwn || snapshot.data == compared else { throw .conflict }
        // Lo del iPhone cambió mientras se miraba, o después de la subida que creó el fichero sin que
        // volviera la respuesta: se sube encima de la versión que se acaba de conocer.
        guard snapshot.data == compared, revision == comparedRevision else { return false }
        settings.hasPendingUpload = false
        await saveSettings()
        refreshStatus()
        return true
    }

    /// Sube y, si GitHub lo rechaza por conflicto, mira si el `db.json` lo ha cambiado alguien de verdad
    /// (GitHub también da 409 si otro fichero del repo cambia mientras se sube, el `salud.json`). Si ya
    /// tiene estos datos, no hay nada que subir; si lo que tiene es de este iPhone (la versión conocida,
    /// o una subida anterior que llegó sin que volviera la respuesta), se sube encima. Solo si tiene
    /// otra cosa, o si vuelve a chocar (una rama protegida), es un conflicto.
    private func push(_ snapshot: TrainingData, to target: Target) async throws(RemoteError) -> RemoteVersion {
        // Los de antes de subir: bajar de GitHub mientras tanto no hace propia la versión bajada.
        let known = settings
        do {
            return try await send(snapshot, to: target, replacing: known.version)
        } catch .conflict {
            let current: RemoteSnapshot
            do {
                current = try await remote.fetch(target.location, token: target.token)
            } catch .notFound {
                throw .conflict
            }
            if current.data == snapshot { return current.version }
            guard known.isOwn(current.version) else { throw .conflict }
            return try await send(snapshot, to: target, replacing: current.version)
        }
    }

    /// Un envío, con su versión apuntada antes de que salga: así se reconoce aunque la respuesta se
    /// pierda o iOS cierre la app.
    private func send(_ snapshot: TrainingData, to target: Target,
                      replacing version: RemoteVersion?) async throws(RemoteError) -> RemoteVersion {
        try await remote.push(snapshot, to: target.location, token: target.token, replacing: version, on: clock.today(),
                              announcing: { await self.noteSent($0) })
    }

    private func noteSent(_ version: RemoteVersion) async {
        settings.noteSent(version)
        await saveSettings()
    }

    // MARK: - Bajar

    /// «Sustituir por los datos de GitHub» y conflicto → «Usar los de GitHub»: lo remoto sustituye a lo
    /// local, aunque hubiera algo pendiente.
    public func download() async -> DownloadResult {
        guard let target else { return .notConfigured }
        guard let snapshot = try? await remote.fetch(target.location, token: target.token) else { return .failed }
        await apply(snapshot)
        return .applied(data)
    }

    /// `applyRemoteDB`: lo de GitHub sustituye a lo local, y su versión es la conocida.
    private func apply(_ snapshot: RemoteSnapshot) async {
        cancelScheduledUpload()
        data = snapshot.data
        isLoaded = true
        revision += 1
        try? await writeData()
        settings.hasPendingUpload = false
        settings.hasConflict = false
        settings.confirm(snapshot.version)
        await saveSettings()
        refreshStatus()
    }

    // MARK: - Configuración

    /// Lo guardado, para rellenar Ajustes (la PWA enseña el token en claro en su campo).
    public var configuration: (location: SyncLocation?, token: String?) {
        (settings.location, token)
    }

    /// Probar la conexión (al guardar los ajustes): pregunta a GitHub sin tocar los datos. `nil` =
    /// conecta y el fichero es un `db.json` válido.
    public func testConnection(_ location: SyncLocation, token: String) async -> RemoteError? {
        do {
            _ = try await remote.fetch(location, token: token)
            return nil
        } catch {
            return error
        }
    }

    /// Guarda dónde está el `db.json` y el token. Con la app vacía (recién instalada) baja los
    /// datos de GitHub; la PWA subía los locales, y aquí eso machacaría los datos de verdad con
    /// nada. Con datos locales, los sube solo si GitHub no tiene el fichero o tiene lo mismo; si
    /// tiene otra cosa, el conflicto (revisión del 2026-12-05: antes subía encima sin mirar). Con un
    /// entreno en curso no se sube nada: al terminarlo. «Al día» solo si la bajada o la subida salen
    /// bien; si no se pudo comparar, «sin comprobar».
    public func configure(_ location: SyncLocation, token newToken: String) async throws -> ConfigureResult {
        try await credentials.setToken(newToken)
        token = newToken
        cancelScheduledUpload()
        settings.location = location
        settings.confirm(nil)
        settings.hasConflict = false
        try await writeSettings()
        // Aunque hubiera algo pendiente: aún no se ha podido mirar qué hay en GitHub.
        setStatus(.unverified)
        if data.isEmpty {
            do {
                await apply(try await remote.fetch(location, token: newToken))
                return .downloaded(data)
            } catch .notFound {
                // Aún no hay fichero: se crea con lo del iPhone, que no pisa nada.
            } catch {
                return .downloadFailed
            }
        }
        settings.hasPendingUpload = true
        try await writeSettings()
        refreshStatus()
        guard !isWorkoutActive else { return .waitingForWorkout }
        return switch await upload() {
        case .uploaded: .uploaded
        case .conflict: .conflict
        case .unreachable, .failed, .notConfigured: .uploadFailed
        }
    }

    /// Dónde se sincroniza y con qué token; `nil` sin GitHub configurado. Lo de Salud va al mismo
    /// sitio (`HealthExport`).
    public var syncTarget: Target? { target }

    // MARK: - Ayudas

    private var target: Target? {
        guard let location = settings.location, let token, !token.isEmpty else { return nil }
        return (location, token)
    }

    private var isWorkoutActive: Bool {
        data.history.isWorkoutActive(on: clock.today())
    }

    /// La versión de GitHub que se conoce, guardada para el próximo arranque.
    private func remember(_ version: RemoteVersion?) async {
        guard settings.version != version else { return }
        settings.confirm(version)
        await saveSettings()
        refreshStatus()
    }

    /// El conflicto se guarda: sigue abierto aunque iOS cierre la app.
    private func openConflict() async {
        settings.hasConflict = true
        await saveSettings()
        refreshStatus()
    }

    private func saveSettings() async {
        try? await writeSettings()
    }

    /// Escribe siempre lo último, no lo que había al pedirlo.
    private func writeSettings() async throws {
        try await settingsWrites.enqueue { [settingsStore] in try await settingsStore.save(await self.settings) }.value
    }

    private func writeData() async throws {
        try await dataWrites.enqueue { [store] in try await store.save(await self.data) }.value
    }

    /// El estado que sale de lo guardado en `sync.json`: con algo pendiente o un conflicto, pendiente;
    /// «al día», solo si se conoce la versión de GitHub.
    private func refreshStatus() {
        setStatus(settings.hasPendingUpload || settings.hasConflict ? .pending : settings.version == nil ? .unverified : .ok)
    }

    private func setStatus(_ state: SyncState) {
        let configured = target != nil
        let state = configured ? state : .disabled
        let new = SyncStatus(state: state, conflict: configured && settings.hasConflict,
                             waitingForWorkout: state == .pending && isWorkoutActive)
        guard new != status else { return }
        status = new
        continuation.yield(.status(new))
    }
}
