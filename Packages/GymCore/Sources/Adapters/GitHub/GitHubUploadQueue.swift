import Application

/// Las subidas a GitHub, de una en una: cada una es un commit, y dos a la vez en el mismo repo (el
/// `db.json` y el `salud.json`) hacen que GitHub rechace una con un 409 aunque sean ficheros distintos.
/// Lo que sube al mismo repo comparte la cola (`CompositionRoot`).
public actor GitHubUploadQueue {
    /// Acaba cuando acaba la última subida puesta en la cola.
    private var last: Task<Void, Never>?

    public init() {}

    /// Hace la subida cuando han acabado las anteriores, bien o mal.
    func run<Value: Sendable>(_ upload: @escaping @Sendable () async throws(RemoteError) -> Value) async throws(RemoteError) -> Value {
        let previous = last
        let task = Task { () async -> Result<Value, RemoteError> in
            await previous?.value
            do throws(RemoteError) {
                return .success(try await upload())
            } catch {
                return .failure(error)
            }
        }
        last = Task { _ = await task.value }
        return try await task.value.get()
    }
}
