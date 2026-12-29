/// Las escrituras de un fichero, de una en una y en el orden en que se piden. Sin esto, dos cambios
/// casi a la vez (lo tecleado, que se aplica al salir del campo, y el botón que se toca) podían llegar
/// al disco al revés y quedarse guardado el primero (2026-12-29, 83 de 200 veces con ficheros de verdad).
struct SerialWrites {
    private var last: Task<Void, any Error>?

    /// Pone `write` en la cola. Una escritura que falla no para las siguientes.
    mutating func enqueue(_ write: @escaping @Sendable () async throws -> Void) -> Task<Void, any Error> {
        let previous = last
        let task = Task {
            _ = await previous?.result
            try await write()
        }
        last = task
        return task
    }
}
