import Domain

/// Los textos de la pestaña Progreso (`views/estadisticas.js`).
public enum ProgressText {
    /// Como su pestaña (la PWA: «Estadísticas»; decisión del usuario, 2026-10-27).
    public static let title = "Progreso"
    public static let exercisesTitle = "Ejercicios"
    /// La pantalla con todos, también los que ya no están en ninguna rutina.
    public static let allExercises = "Todos los ejercicios"
    /// Las barras de los grupos, con su unidad en el título (#137; antes, «Grupos musculares»).
    public static let groupsTitle = "Series por semana"
    public static let recentSessions = "Últimas sesiones"
    /// Sin nada que comparar (repaso de la HIG, 2026-10-28).
    public static let emptyTitle = "Aún no hay progreso"
    public static let emptyMessage = "Termina un par de entrenos y aquí verás qué avanza y qué se estanca."
    // Las etiquetas sueltas empiezan en mayúscula, como en iOS (repaso de la HIG, 2026-10-28).
    public static let direct = "Directo"
    public static let indirect = "Indirecto"
    public static let setsHeader = "series"
    public static let sessionsHeader = "· sesiones"

    /// Una fila del desglose de un grupo: "6 · 3", series y sesiones.
    public static func setsAndSessions(sets: Int, sessions: Int) -> String { "\(sets) · \(sessions)" }

    public static func window(weeks: Int) -> String { "Últimas \(weeks) semanas" }

    /// "1 de 3 estancados" o, sin ninguno, "Nada estancado · 2 progresando".
    public static func exercisesSubtitle(stalled: Int, total: Int, progressing: Int) -> String {
        stalled > 0 ? "\(stalled) de \(total) \(total == 1 ? "estancado" : "estancados")" : "Nada estancado · \(progressing) progresando"
    }

    /// "10–20 por semana": la franja, en la unidad de las barras.
    public static func referenceBand(_ range: ClosedRange<Int>) -> String {
        "\(range.lowerBound)–\(range.upperBound) por semana"
    }

    /// Las series por semana de un grupo, con un decimal como mucho ("12,8", "11").
    public static func perWeek(_ sets: Double) -> String { oneDecimal(sets) }

    /// Lo que dice VoiceOver del dibujo del cuerpo: "Más trabajo: espalda, 14 series por semana. Menos:
    /// tríceps, 5". `groups`, de más a menos series; sin ninguno que se pinte, nada.
    public static func bodySummary(_ groups: [GroupSets], weeks: Double) -> String? {
        let drawn = groups.filter { BodyMap.draws($0.group) }
        guard let most = drawn.first, let least = drawn.last else { return nil }
        func name(_ group: GroupSets) -> String { GroupText.name(group.group).lowercased() }
        let sets = perWeek(most.totalPerWeek(weeks: weeks))
        let summary = "Más trabajo: \(name(most)), \(sets) \(sets == "1" ? "serie" : "series") por semana"
        guard drawn.count > 1 else { return summary }
        return "\(summary). Menos: \(name(least)), \(perWeek(least.totalPerWeek(weeks: weeks)))"
    }

    /// El aviso de los que no tienen grupo: cuentan en su barra, pero no están en el dibujo.
    public static func withoutGroup(_ count: Int) -> String {
        let (verb, pronoun) = count == 1 ? ("sale", "le") : ("salen", "les")
        return "\(Plural.exercises(count)) sin grupo no \(verb) en el dibujo. Se \(pronoun) pone en el catálogo, dentro de \(allExercises)."
    }

    /// El peso de la fila, a la derecha: nada sin peso, ni cuando la frase ya lo dice
    /// («14 → 15 kg en 3 semanas»).
    public static func weight(_ progress: ExerciseProgress) -> String? {
        guard progress.weight > 0, !saysWeight(progress) else { return nil }
        return LogText.weight(progress.weight)
    }

    /// Lo que cambió desde el récord, debajo de la frase de un estancado: "1.ª serie 11 → 12 · última 8 → 6".
    public static func setsChange(_ change: SetsChange) -> String {
        "1.ª serie \(change.firstFrom) → \(change.firstTo) · última \(change.lastFrom) → \(change.lastTo)"
    }

    /// Series indirectas con un decimal como mucho ("2,5", "3").
    public static func indirectSets(_ sets: Double) -> String { oneDecimal(sets) }

    private static func oneDecimal(_ value: Double) -> String {
        LogText.decimal((value * 10).rounded() / 10)
    }

    // MARK: - Todos los ejercicios

    /// El filtro de los que ya no están en ninguna rutina.
    public static let former = "Antiguos"
    public static let noExercises = "Aún no has hecho ninguno"
    public static let noExercisesMessage = "Los que no tienen entrenos están en el catálogo."
    public static let noFormer = "Ninguno antiguo"
    public static let noFormerMessage = "Aquí salen los que has hecho y ya no están en ninguna rutina."

    public static func count(_ exercises: Int) -> String { Plural.exercises(exercises) }

    /// "Última vez, 5 mar 2026": la de uno antiguo, con el año, que puede ser otro.
    public static func lastTime(_ date: LocalDate) -> String { "Última vez, \(DateText.dayMonth(date)) \(date.year)" }

    /// Una fila en una frase, para VoiceOver.
    public static func spokenExercise(_ name: String, log: ExerciseLog, lastTime: String?) -> String {
        [name, LogText.spoken(log), lastTime].compactMap(\.self).joined(separator: ", ")
    }

    // MARK: - Frases de cada ejercicio

    /// Duración en palabras: días hasta dos semanas, semanas hasta dos meses y luego meses.
    public static func span(days: Int) -> String {
        if days < 14 { return days == 1 ? "1 día" : "\(days) días" }
        if days < 60 { return "\(Int((Double(days) / 7).rounded())) semanas" }
        return "\(Int((Double(days) / 30).rounded())) meses"
    }

    /// Lo que ha pasado con el ejercicio. Describe, nunca recomienda: la app no ve descanso,
    /// comida, estrés ni esfuerzo real, que es lo primero que habría que mirar.
    public static func phrase(_ progress: ExerciseProgress) -> String {
        switch progress.status {
        case .noTrack:
            return "\(Plural.sessions(progress.sessionCount)), aún sin recorrido"
        case .progressing:
            if saysWeight(progress), let from = progress.weightFrom, let to = progress.weightTo {
                return "\(LogText.kilograms(from)) → \(LogText.kilograms(to)) kg en \(span(days: progress.spanDays ?? 0))"
            }
            // Sin llegar al umbral del estancado y con el récord en la primera sesión de la ventana,
            // «35 → 35» no diría nada (decisión del usuario, 2026-11-27).
            if progress.sessionsWithoutRecord > 0, progress.repsFrom == progress.repsTo {
                return withoutRecord(progress)
            }
            return "\(progress.repsFrom ?? 0) → \(progress.repsTo ?? 0) reps al mismo peso"
        case .stalled:
            if progress.allHit == true {
                return "\(Plural.sessions(progress.stallSessions)) \(progress.stallSessions == 1 ? "idéntica" : "idénticas"), ninguna rep fallada"
            }
            return withoutRecord(progress)
        }
    }

    /// "4 sesiones sin superar 40 reps". En sesiones y no en tiempo: tras un parón, «2 meses sin
    /// superar» eran dos sesiones (decisión del usuario, 2026-11-02).
    private static func withoutRecord(_ progress: ExerciseProgress) -> String {
        "\(Plural.sessions(progress.sessionsWithoutRecord)) sin superar \(progress.bestReps) reps"
    }

    /// Si la frase cuenta una subida de peso.
    private static func saysWeight(_ progress: ExerciseProgress) -> Bool {
        guard progress.status == .progressing, let from = progress.weightFrom, let to = progress.weightTo else { return false }
        return to > from
    }
}
