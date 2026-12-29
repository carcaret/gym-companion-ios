import Domain

/// Los textos del entreno en curso (rediseño, 2026-12-27) que no estaban en `TodayText`.
public enum WorkoutText {
    /// Pequeño, en la cabecera (antes, «Finalizar entreno» abajo). La confirmación es la de siempre.
    public static let finish = "Terminar"

    /// Debajo del título: «23:41 · 7 ejercicios · récord». Sin el tiempo si no se sabe cuándo empezó.
    public static func status(elapsed: Duration?, exercises: Int, hasRecord: Bool) -> String {
        [elapsed.map(WatchText.duration), exercises == 0 ? Plural.noExercises : Plural.exercises(exercises), hasRecord ? TodayText.record : nil]
            .compactMap(\.self).joined(separator: " · ")
    }

    // La pantalla de bloqueo
    /// Debajo del día, con todos los ejercicios cerrados.
    public static let inProgress = "Entreno en curso"

    // La tarjeta
    /// Más peso que nunca, o más reps con el peso más alto: una sola insignia (decisión del usuario,
    /// 2026-12-27; antes, «Volumen» y «e1RM»).
    public static let record = "Récord"
    /// La unidad, al lado del peso en grande.
    public static let kilograms = "kg"
    /// Donde va la nota fija de un ejercicio que no la tiene.
    public static let addNote = "Añadir nota"

    // El descanso
    public static let rest = "Descanso"
    /// "1:30 entre series".
    public static let restHint = "\(WatchText.duration(RestTimer.alertAfter)) entre series"
    public static let startRest = "Empezar"
    public static let stopRest = "Seguir"
    /// En la pantalla de bloqueo, donde nada dice al lado que es el descanso.
    public static let takeRest = "Descansar"
    /// "de 1:30", y al cumplirse, "A por la siguiente".
    public static func restDetail(_ state: RestTimer.State) -> String {
        switch state {
        case .idle: restHint
        case .resting: "de \(WatchText.duration(RestTimer.alertAfter))"
        case .overdue: WatchText.restOverdue
        }
    }
    /// Lo que lleva descansando, o "Descanso" a cero.
    public static func restTitle(_ state: RestTimer.State) -> String {
        switch state {
        case .idle: rest
        case .resting(let elapsed), .overdue(let elapsed): WatchText.duration(elapsed)
        }
    }
    public static func restAction(_ state: RestTimer.State) -> String {
        state == .idle ? startRest : stopRest
    }
}
