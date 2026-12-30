/// Deslizar el dedo en vertical durante la serie pasa de ejercicio, de uno en uno: hacia arriba, el
/// siguiente; hacia abajo, el anterior. La corona no, que se giraba sin querer con la muñeca.
public enum ExerciseSwipe {
    /// Lo que tiene que moverse el dedo, en puntos, para no ser un toque.
    public static let minimumDistance: Double = 20

    /// Cuántos ejercicios se avanza con lo que se ha movido el dedo; 0 si se queda corto o va de lado, que
    /// es cambiar de página.
    public static func step(horizontal: Double, vertical: Double) -> Int {
        guard abs(vertical) >= minimumDistance, abs(vertical) > abs(horizontal) else { return 0 }
        return vertical < 0 ? 1 : -1
    }
}
