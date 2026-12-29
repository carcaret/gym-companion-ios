/// Lo que se atenúa en el reloj.
enum WatchOpacity {
    /// Con la muñeca bajada, todo.
    static let wristDown = 0.6
    /// Los detalles de un ejercicio saltado (el «Saltado», no).
    static let skipped = 0.45
    /// El icono de un botón que no se puede tocar: watchOS solo atenúa su fondo.
    static let disabled = 0.35
}
