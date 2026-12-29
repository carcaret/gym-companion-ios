import Application
import Domain
import GymCoreTesting
import Testing

private typealias F = SyncFixtures

/// Lo que la app añade a la política de la PWA, o lo que la PWA hacía sin test.
@Suite("Repositorio de datos con sincronización", .timeLimit(.minutes(1)))
struct TrainingRepositoryTests {
    @Test("sin GitHub configurado, el indicador está desactivado y no se toca la red")
    func disabled() async throws {
        let harness = SyncHarness(configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.status == SyncStatus(state: .disabled, conflict: false))
        #expect(await repository.synchronize() == .nothing)
        try await repository.update(F.finishedWorkout())
        await repository.flush()
        #expect(await harness.remote.fetches == 0)
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await repository.status.state == .disabled)
    }

    @Test("con cambios pendientes, el indicador arranca en pendiente")
    func startsPending() async throws {
        let harness = SyncHarness(pending: true)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.status.state == .pending)
    }

    @Test("el primer arranque con GitHub configurado baja los datos de GitHub")
    func firstLaunchDownloads() async throws {
        let harness = SyncHarness(local: nil, remote: F.finishedWorkout())
        let data = try await harness.repository().start()
        #expect(data == F.finishedWorkout())
        #expect(await harness.savedLocally == F.finishedWorkout())
    }

    @Test("el primer arranque sin poder bajar de GitHub arranca con los datos iniciales")
    func firstLaunchOffline() async throws {
        let harness = SyncHarness(local: nil)
        await harness.remote.fail(fetch: .unreachable)
        #expect(try await harness.repository().start() == TrainingData())
    }

    @Test("dos cambios casi a la vez: en el iPhone queda guardado el último, aunque el primero tarde más en escribirse")
    func lastChangeIsTheOneSaved() async throws {
        let store = SlowFirstSaveStore()
        let harness = SyncHarness(configured: false)
        let repository = TrainingRepository(
            store: store, settings: InMemorySyncSettingsStore(storage: harness.settings), credentials: InMemoryCredentialStore(),
            remote: InMemoryRemote(storage: harness.remote), clock: FixedClock(F.today), background: harness.background
        )
        _ = try await repository.start()
        let first = Task { try await repository.update(F.adding(Exercise(id: "a", name: "A"))) }
        await store.firstSaveStarted()
        let last = F.adding(Exercise(id: "b", name: "B"))
        let second = Task { try await repository.update(last) }
        // El segundo ya está en el repositorio cuando se suelta la primera escritura.
        while await repository.data != last { await Task.yield() }
        await store.releaseFirstSave()
        try await first.value
        try await second.value
        #expect(await store.data == last)
    }

    @Test("varios cambios seguidos se suben de una vez")
    func debounce() async throws {
        let harness = SyncHarness()
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        try await repository.update(F.adding(Exercise(id: "a", name: "A")))
        try await repository.update(F.adding(Exercise(id: "b", name: "B")))
        try await repository.update(F.finishedWorkout())
        await repository.flush()
        #expect(await harness.remote.pushes.map(\.data) == [F.finishedWorkout()])
    }

    @Test("una subida diferida que se cancela con un cambio nuevo no sale dos veces")
    func rescheduling() async throws {
        let harness = SyncHarness()
        let repository = harness.repository()
        _ = try await repository.start()
        try await repository.update(F.adding(Exercise(id: "a", name: "A")))
        await repository.nextAutoSave()
        try await repository.update(F.finishedWorkout())
        await repository.nextAutoSave()
        #expect(await harness.remote.pushes.last?.data == F.finishedWorkout())
        #expect(await harness.hasPendingUpload == false)
    }

    @Test("un cambio mientras se sube sigue pendiente: no se marca como subido lo que no se subió")
    func editDuringUpload() async throws {
        let harness = SyncHarness()
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        await harness.remote.holdPushes()
        let upload = Task { try await repository.saveAndUpload(F.finishedWorkout()) }
        await harness.remote.waitForHeldPush()
        let edited = F.adding(Exercise(id: "nuevo", name: "Nuevo"), to: F.finishedWorkout())
        try await repository.update(edited)
        await harness.remote.releasePushes()

        #expect(try await upload.value == .uploaded)
        #expect(await harness.hasPendingUpload)
        #expect(await repository.status.state == .pending)
        await repository.flush()
        #expect(await harness.remote.pushes.last?.data == edited)
        #expect(await harness.hasPendingUpload == false)
    }

    @Test("dos subidas a la vez van una detrás de otra, sin falso conflicto")
    func serialUploads() async throws {
        let harness = SyncHarness()
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        async let first = repository.saveAndUpload(F.finishedWorkout())
        async let second = repository.saveAndUpload(F.adding(Exercise(id: "dominadas", name: "Dominadas")))
        #expect(try await [first, second] == [.uploaded, .uploaded])
        #expect(await repository.status == SyncStatus(state: .ok, conflict: false))
    }

    // MARK: - Botones de Ajustes y del conflicto

    @Test("conflicto → Subir local: baja el sha actual y machaca GitHub con lo local")
    func keepLocal() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        // Alguien editó db.json a mano.
        await harness.remote.fail()
        await harness.remote.replace(with: F.adding(Exercise(id: "a_mano", name: "A mano")), version: "sha_a_mano")

        #expect(await repository.keepLocal() == .uploaded)
        #expect(await repository.status == SyncStatus(state: .ok, conflict: false))
        #expect(await harness.remote.data == F.finishedWorkout())
        #expect(await harness.remote.pushes.last?.replacing == RemoteVersion("sha_a_mano"))
    }

    @Test("conflicto → Subir local sin conexión: sigue el conflicto")
    func keepLocalOffline() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        await harness.remote.fail(fetch: .unreachable, push: .unreachable)
        #expect(await repository.keepLocal() == .unreachable)
        #expect(await repository.status == SyncStatus(state: .pending, conflict: true))
    }

    @Test("conflicto → Bajar GitHub: lo remoto sustituye a lo local y se acaba el conflicto")
    func keepRemote() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        #expect(await repository.download() == .applied(F.base))
        #expect(await repository.status == SyncStatus(state: .ok, conflict: false))
        #expect(await harness.savedLocally == F.base)
    }

    @Test("bajar de GitHub cancela la subida programada de lo que había antes")
    func downloadCancelsScheduledUpload() async throws {
        let harness = SyncHarness()
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        try await repository.update(F.finishedWorkout())
        _ = await repository.download()
        await repository.flush()
        #expect(await harness.remote.pushes.isEmpty)
    }

    @Test("probar conexión no cambia los datos locales")
    func testConnection() async throws {
        let harness = SyncHarness(remote: F.adding(Exercise(id: "sentadilla", name: "Sentadilla")))
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.testConnection(SyncFixtures.location, token: "ghp_test") == nil)
        #expect(await repository.data == F.base)
        #expect(await harness.savedLocally == F.base)
    }

    @Test("probar conexión distingue el código de error y la falta de red")
    func testConnectionErrors() async throws {
        let harness = SyncHarness()
        let repository = harness.repository()
        await harness.remote.fail(fetch: .unauthorized)
        #expect(await repository.testConnection(SyncFixtures.location, token: "malo") == .unauthorized)
        await harness.remote.fail(fetch: .unreachable)
        #expect(await repository.testConnection(SyncFixtures.location, token: "x") == .unreachable)
        await harness.remote.fail(fetch: .invalidContent)
        #expect(await repository.testConnection(SyncFixtures.location, token: "x") == .invalidContent)
    }

    // MARK: - Configurar GitHub

    @Test("configurar GitHub con la app recién instalada baja los datos, no sube los vacíos")
    func configureFreshInstall() async throws {
        let harness = SyncHarness(local: nil, remote: F.finishedWorkout(), configured: false)
        let repository = harness.repository()
        #expect(try await repository.start() == TrainingData())

        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .downloaded(F.finishedWorkout()))
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.savedLocally == F.finishedWorkout())
        #expect(await harness.settings.settings.location == SyncFixtures.location)
        #expect(await harness.credentials.token == SyncFixtures.token)
        #expect(await repository.status == SyncStatus(state: .ok, conflict: false))
    }

    // Revisión del 2026-12-05 (I2): antes subía encima del sha que acababa de pedir, sin mirar qué
    // había, y este test lo daba por bueno («los sube, como la PWA»).
    @Test("I2: configurar GitHub con datos locales y otros en GitHub no pisa nada: abre el conflicto")
    func configureWithData() async throws {
        let harness = SyncHarness(remote: F.base, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        try await repository.update(F.finishedWorkout())

        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .conflict)
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.remote.data == F.base)
        #expect(await harness.savedLocally == F.finishedWorkout())
        #expect(await repository.status == SyncStatus(state: .pending, conflict: true))
        // Y no se sube solo después.
        #expect(await repository.synchronize() == .nothing)
        try await repository.update(F.adding(Exercise(id: "dominadas", name: "Dominadas"), to: F.finishedWorkout()))
        await repository.flush()
        #expect(await harness.remote.pushAttempts == 0)
    }

    @Test("configurar GitHub con datos locales y sin el fichero en GitHub los sube y lo crea")
    func configureWithDataCreates() async throws {
        let harness = SyncHarness(remote: nil, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        try await repository.update(F.finishedWorkout())

        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .uploaded)
        #expect(await harness.remote.data == F.finishedWorkout())
        #expect(await harness.remote.pushes.first?.replacing == nil)
        #expect(await repository.status == SyncStatus(state: .ok))
    }

    @Test("configurar GitHub con datos locales y lo mismo en GitHub: al día sin subir nada")
    func configureWithSameData() async throws {
        let harness = SyncHarness(remote: F.base, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .uploaded)
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.hasPendingUpload == false)
        #expect(await harness.settings.settings.version == RemoteVersion("sha_remote"))
        #expect(await repository.status == SyncStatus(state: .ok))
    }

    @Test("configurar GitHub con datos locales durante el entreno no sube nada: espera a terminarlo")
    func configureDuringWorkout() async throws {
        let harness = SyncHarness(local: F.activeWorkout(), remote: nil, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .waitingForWorkout)
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await repository.status == SyncStatus(state: .pending, waitingForWorkout: true))
        #expect(try await repository.saveAndUpload(F.finishedWorkout()) == .uploaded)
        #expect(await harness.remote.data == F.finishedWorkout())
    }

    @Test("configurar GitHub con la app vacía y sin el fichero en GitHub lo crea con lo del iPhone")
    func configureFreshCreates() async throws {
        let harness = SyncHarness(local: nil, remote: nil, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .uploaded)
        #expect(await harness.remote.data == TrainingData())
        #expect(await repository.status == SyncStatus(state: .ok))
    }

    // Revisión del 2026-12-05 (C1): un cambio sin GitHub configurado deja algo pendiente; configurar
    // sin poder bajar decía «al día» y, al volver la red, se subían los datos iniciales encima del
    // db.json de verdad.
    @Test("C1: con la app vacía, algo pendiente y la bajada fallida, al volver la red no pisa GitHub: conflicto")
    func configureFreshPendingNeverOverwrites() async throws {
        var touched = TrainingData()
        touched.routines[0].name = "Renombrada"
        #expect(touched.isEmpty)
        let harness = SyncHarness(local: touched, remote: F.finishedWorkout(), configured: false, pending: true)
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        await harness.remote.fail(fetch: .unreachable, push: .unreachable)
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .downloadFailed)
        #expect(await repository.status.state == .unverified)

        await harness.remote.fail()
        _ = await repository.synchronize()
        await repository.flush()
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.remote.data == F.finishedWorkout())
        #expect(await repository.status.conflict)
        #expect(await harness.savedLocally == touched)
    }

    @Test("C1: con la bajada fallida y un entreno apuntado después, tampoco pisa GitHub")
    func configureFreshThenWorkoutNeverOverwrites() async throws {
        let harness = SyncHarness(local: nil, remote: F.finishedWorkout(), configured: false)
        let repository = harness.repositoryWithoutTimer()
        _ = try await repository.start()
        await harness.remote.fail(fetch: .unreachable, push: .unreachable)
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .downloadFailed)
        var data = TrainingData()
        data.history = [Session(date: F.today, routineID: "DIA1", completed: true)]
        _ = try await repository.saveAndUpload(data)

        await harness.remote.fail()
        _ = await repository.synchronize()
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.remote.data == F.finishedWorkout())
        #expect(await repository.status.conflict)
    }

    @Test("cambiar de repositorio olvida el sha del anterior")
    func reconfigureForgetsVersion() async throws {
        let harness = SyncHarness(remoteVersion: "sha_viejo")
        let repository = harness.repository()
        _ = try await repository.start()
        _ = await repository.synchronize()
        await harness.remote.replace(with: F.base, version: "sha_otro_repo")
        let other = SyncLocation(repository: "u/otro", branch: "main", path: "db.json")
        _ = try await repository.configure(other, token: SyncFixtures.token)
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        #expect(await harness.remote.pushes.first?.replacing == RemoteVersion("sha_otro_repo"))
    }

    @Test("configurar con la app recién instalada y GitHub caído deja la configuración guardada, sin comprobar")
    func configureFreshOffline() async throws {
        let harness = SyncHarness(local: nil, configured: false)
        let repository = harness.repository()
        _ = try await repository.start()
        await harness.remote.fail(fetch: .unreachable)
        #expect(try await repository.configure(SyncFixtures.location, token: SyncFixtures.token) == .downloadFailed)
        #expect(await harness.settings.settings.location == SyncFixtures.location)
        #expect(await harness.remote.pushAttempts == 0)
        // No dice «al día»: no se ha podido comparar.
        #expect(await repository.status == SyncStatus(state: .unverified))
    }

    // MARK: - El sha y el conflicto sobreviven a cerrar la app (revisión del 2026-12-05, I1)

    @Test("I1: con cambios pendientes y GitHub cambiado mientras la app estaba cerrada, conflicto, no pisa")
    func pendingAfterRemoteChange() async throws {
        let harness = SyncHarness(local: F.finishedWorkout(), remote: F.base, pending: true)
        await harness.remote.replace(with: F.adding(Exercise(id: "a_mano", name: "A mano")), version: "sha_a_mano")
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.synchronize() == .failed)
        #expect(await harness.remote.data == F.adding(Exercise(id: "a_mano", name: "A mano")))
        #expect(await repository.status == SyncStatus(state: .pending, conflict: true))
    }

    @Test("I1: un conflicto abierto sigue al reabrir la app: no se sube nada hasta que se elija")
    func conflictSurvivesRestart() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let first = harness.repositoryWithoutTimer()
        _ = try await first.start()
        #expect(try await first.saveAndUpload(F.finishedWorkout()) == .conflict)

        // iOS cierra la app; GitHub vuelve a aceptar subidas.
        await harness.remote.fail()
        let second = harness.repository()
        _ = try await second.start()
        #expect(await second.status == SyncStatus(state: .pending, conflict: true))
        #expect(await second.synchronize() == .nothing)
        try await second.update(F.adding(Exercise(id: "dominadas", name: "Dominadas"), to: F.finishedWorkout()))
        await second.flush()
        #expect(try await second.saveAndUpload(F.finishedWorkout()) == .conflict)
        #expect(await harness.remote.pushes.isEmpty)
        #expect(await harness.remote.data == F.base)

        #expect(await second.keepLocal() == .uploaded)
        #expect(await harness.remote.data == F.finishedWorkout())
        #expect(await second.status == SyncStatus(state: .ok))
        #expect(await harness.settings.settings.hasConflict == false)
    }

    @Test("la versión conocida se guarda en sync.json al subir y al bajar")
    func versionPersisted() async throws {
        let harness = SyncHarness()
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(try await repository.saveAndUpload(F.finishedWorkout()) == .uploaded)
        let uploaded = await harness.remote.version
        #expect(await harness.settings.settings.version == uploaded)

        await harness.remote.replace(with: F.adding(Exercise(id: "dominadas", name: "Dominadas")), version: "sha_nuevo")
        _ = await repository.synchronize()
        #expect(await harness.settings.settings.version == RemoteVersion("sha_nuevo"))
    }

    @Test("sin versión conocida arranca «sin comprobar» y queda al día al comparar con GitHub")
    func unverifiedUntilCompared() async throws {
        let harness = SyncHarness(synced: false)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.status == SyncStatus(state: .unverified))
        await harness.remote.fail(fetch: .unreachable)
        #expect(await repository.synchronize() == .nothing)
        #expect(await repository.status == SyncStatus(state: .unverified))
        await harness.remote.fail()
        #expect(await repository.synchronize() == .nothing)
        #expect(await repository.status == SyncStatus(state: .ok))
        #expect(await harness.settings.settings.version == RemoteVersion("sha_remote"))
    }

    // Revisión del 2026-12-05: un 409/422 que no es de versión (una rama protegida) deja el
    // conflicto; se sale sin perder lo local cambiando la rama en los ajustes.
    @Test("conflicto → Subir local que vuelve a chocar: sigue el conflicto y lo del iPhone se queda")
    func keepLocalRejected() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        #expect(await repository.keepLocal() == .conflict)
        #expect(await repository.status == SyncStatus(state: .pending, conflict: true))
        #expect(await harness.savedLocally == F.finishedWorkout())
        #expect(await harness.settings.settings.hasConflict)

        await harness.remote.fail()
        await harness.remote.replace(with: F.finishedWorkout(), version: "sha_otra_rama")
        let other = SyncLocation(repository: "u/r", branch: "otra", path: "db.json")
        #expect(try await repository.configure(other, token: SyncFixtures.token) == .uploaded)
        #expect(await repository.status == SyncStatus(state: .ok))
    }

    // MARK: - Volver a tener red o volver a la app

    @Test("al volver la red con algo pendiente se sube")
    func networkBack() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(fetch: .unreachable, push: .unreachable)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        await harness.remote.fail()
        #expect(await repository.synchronize() == .uploaded)
    }

    @Test("con un conflicto abierto, volver la red no sube nada")
    func networkBackWithConflict() async throws {
        let harness = SyncHarness()
        await harness.remote.fail(push: .conflict)
        let repository = harness.repository()
        _ = try await repository.start()
        _ = try await repository.saveAndUpload(F.finishedWorkout())
        let attempts = await harness.remote.pushAttempts
        #expect(await repository.synchronize() == .nothing)
        #expect(await harness.remote.pushAttempts == attempts)
    }

    @Test("con un entreno en curso y algo pendiente, sincronizar no sube")
    func synchronizeDuringWorkout() async throws {
        let harness = SyncHarness(local: F.activeWorkout(), pending: true)
        let repository = harness.repository()
        _ = try await repository.start()
        #expect(await repository.synchronize() == .nothing)
        #expect(await harness.remote.pushAttempts == 0)
    }

    // Revisión del 2026-10-27: con lo guardado ilegible, `start()` lanzaba pero dejaba los datos
    // vacíos, y al sincronizar se subían a GitHub encima de los de verdad.
    @Test("con lo guardado ilegible no sincroniza: ni sube lo vacío ni pisa el fichero")
    func unreadableDoesNotSync() async throws {
        let harness = SyncHarness(remote: F.finishedWorkout(), pending: true)
        await harness.local.fail(loading: true)
        let repository = harness.repository()
        await #expect(throws: (any Error).self) { try await repository.start() }
        #expect(await repository.synchronize() == .nothing)
        await repository.flush()
        #expect(await harness.remote.pushAttempts == 0)
        #expect(await harness.remote.data == F.finishedWorkout())
        // Sin nada pendiente, tampoco sustituye el fichero por lo remoto sin que se pida.
        let clean = SyncHarness(remote: F.finishedWorkout())
        await clean.local.fail(loading: true)
        let cleanRepository = clean.repository()
        _ = try? await cleanRepository.start()
        #expect(await cleanRepository.synchronize() == .nothing)
        #expect(await clean.local.saves == 0)
    }

    @Test("con lo guardado ilegible, descargar de GitHub lo recupera y vuelve a sincronizar")
    func unreadableRecovers() async throws {
        let harness = SyncHarness(remote: F.finishedWorkout())
        await harness.local.fail(loading: true)
        let repository = harness.repository()
        _ = try? await repository.start()
        #expect(await repository.download() == .applied(F.finishedWorkout()))
        try await repository.update(F.adding(Exercise(id: "dominadas", name: "Dominadas")))
        await repository.flush()
        #expect(await harness.remote.pushes.count == 1)
    }
}

/// Un almacén cuya primera escritura no acaba hasta que se le dice.
private actor SlowFirstSaveStore: TrainingDataStore {
    private(set) var data: TrainingData? = SyncFixtures.base
    private var saves = 0
    private var released = false

    func load() -> TrainingData? { data }

    func save(_ data: TrainingData) async {
        saves += 1
        if saves == 1 { while !released { await Task.yield() } }
        self.data = data
    }

    func firstSaveStarted() async { while saves == 0 { await Task.yield() } }
    func releaseFirstSave() { released = true }
}
