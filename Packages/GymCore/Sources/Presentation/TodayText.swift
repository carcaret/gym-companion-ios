import Domain

/// Los textos de la pestaña Entrenar. Salen de la PWA (`views/hoy.js`), con los cambios que anota cada
/// uno.
public enum TodayText {
    /// La pestaña (rediseño, 2026-12-27; antes, «Rutinas»).
    public static let tab = "Entrenar"
    /// Una rutina sin ejercicios, la primera vez (repaso de la HIG, 2026-10-28).
    public static let emptyRoutineTitle = "Empieza el entreno y añade ejercicios"
    public static let emptyRoutineMessage = "Lo que añadas se queda en la rutina para la próxima vez."
    /// El subtítulo de la barra en el entreno en curso (el `.workout-status` de la PWA).
    public static let inProgress = "En curso"
    /// Junto a «En curso» cuando el entreno ya tiene un récord.
    public static let record = "récord"

    // La cabecera del día (rediseño, 2026-12-27)
    public static let dueToday = "Te toca hoy"
    /// "Último, el 14/12": cuándo se hizo por última vez la rutina que se mira.
    public static func lastDone(_ date: LocalDate) -> String { "Último, el \(DateText.short(date))" }
    /// "7 ejercicios · 25 series"; vacía, "Sin ejercicios".
    public static func contents(exercises: Int, series: Int) -> String {
        exercises == 0 ? Plural.noExercises : "\(Plural.exercises(exercises)) · \(Plural.series(series))"
    }

    // La lista de lo que toca
    public static let planTitle = "Lo que toca"
    /// Junto al título: respecto a qué es la etiqueta de cada ejercicio.
    public static let planDetail = "respecto al objetivo"
    /// La etiqueta de un ejercicio, respecto al objetivo: "+3 reps", lo que falta, o "Sube" si ya se
    /// cumplió (`repsToTarget`, 0).
    public static func targetTag(repsToTarget reps: Int) -> String {
        reps > 0 ? "+\(Plural.reps(reps))" : "Sube"
    }

    /// Un ejercicio de la lista en una frase, para VoiceOver: "Press Banca, 60 kilos, 10, 10, 8, faltan 2
    /// repeticiones". Dice lo mismo que la etiqueta, y lo que se ve como «—».
    public static func spokenExercise(_ name: String, log: ExerciseLog, repsToTarget: Int?) -> String {
        var parts = [name]
        if log.weight > 0 { parts.append(log.weight == 1 ? "1 kilo" : "\(LogText.kilograms(log.weight)) kilos") }
        if log.seriesReps.contains(where: { $0 != nil }) {
            parts += log.seriesReps.map { $0.map(String.init) ?? "sin completar" }
        } else {
            parts.append("\(Plural.series(log.series)) sin completar")
        }
        switch repsToTarget {
        case nil: break
        case 0: parts.append("objetivo cumplido, toca subir")
        case 1: parts.append("falta 1 repetición")
        case let reps?: parts.append("faltan \(reps) repeticiones")
        }
        return parts.joined(separator: ", ")
    }

    public static func pendingSwapNote(to: String, from: String) -> String {
        "Próxima vez: \(to) en vez de \(from)"
    }

    // Tarjetas
    public static let weightLabel = "Peso (kg)"
    public static let seriesLabel = "Series"
    public static let targetRepsLabel = "Reps obj."
    public static let seriesSectionLabel = "Reps por serie"
    public static func seriesLabel(_ index: Int) -> String { "S\(index + 1)" }
    /// Debajo de cada serie, sus reps en la sesión anterior: "antes 9", o "nueva" si no la tenía.
    public static func previousReps(at index: Int, in previous: ExerciseLog?) -> String {
        guard let reps = previous?.seriesReps, reps.indices.contains(index) else { return "nueva" }
        return "antes \(LogText.reps([reps[index]]))"
    }
    /// "Antes, 4 series", si ahora no son las mismas.
    public static func previousSeries(_ previous: Int, current: Int) -> String? {
        previous == current ? nil : "Antes, \(Plural.series(previous))"
    }
    /// El menú de una serie; `index` empieza en 0 y el texto, en 1.
    public static func duplicateSeries(_ index: Int) -> String { "Duplicar serie \(index + 1)" }
    public static func removeSeries(_ index: Int) -> String { "Quitar serie \(index + 1)" }
    public static let swapLabel = "Cambiar por otro"
    public static func skipLabel(skipped: Bool) -> String { skipped ? "Reactivar" : "Saltar" }
    public static func removeLabel(oneOff: Bool) -> String { oneOff ? "Quitar" : "Quitar de rutina" }
    public static let volumeRecord = "Volumen"
    public static let e1rmRecord = "e1RM"

    // Botones
    public static let start = "Empezar"
    /// Volver al entreno en curso desde Entrenar.
    public static let resume = "Seguir con el entreno"
    public static let finish = "Finalizar entreno"
    /// El globo que confirma «Finalizar entreno» (decisión del usuario, 2026-10-31).
    public static let finishTitle = "¿Finalizar el entreno?"
    public static let finishConfirm = "Finalizar"
    public static let addExercise = "Añadir ejercicio"

    // Selectores de ejercicio
    public static let swapTitle = "Cambiar ejercicio"
    /// Debajo del título: el ejercicio que se va a cambiar.
    public static func swapSubtitle(_ exercise: String) -> String { "En lugar de \(exercise)" }
    /// La sección de los candidatos de otro grupo (la del mismo grupo lleva el nombre del grupo).
    public static let otherGroupsSection = "Otros grupos"
    /// La segunda línea de cada ejercicio del selector: "Pecho · En Día 2, Día 3"; `nil` si no hay
    /// nada que decir.
    public static func pickerDetail(group: String?, routines: [String]) -> String? {
        let parts = [group, routines.isEmpty ? nil : "En " + routines.joined(separator: ", ")].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
    public static func addTitle(_ routine: String) -> String { "Añadir a \(routine)" }
    /// Las dos opciones de añadir y de cambiar, siempre a la vista (decisión del usuario, 2026-12-25;
    /// antes, un interruptor «Solo esta sesión» solo al añadir).
    public static let scopeLabel = "Hasta cuándo"
    public static func scope(_ scope: ExerciseScope) -> String {
        switch scope {
        case .today: "Solo hoy"
        case .always: "Siempre"
        }
    }
    /// Al cambiar para siempre uno que ya está cambiado por hoy.
    public static let keepSwapSection = "El que has puesto hoy"
    public static func keepSwap(_ exercise: String) -> String { "Dejar \(exercise) para siempre" }
    /// La fila del selector y el título de su pantalla.
    public static let createExercise = "Crear nuevo ejercicio"
    public static func createNamed(_ name: String) -> String { "Crear «\(name)»" }
    public static let createNameLabel = "Nombre del ejercicio"
    public static let createNamePlaceholder = "Ej: Press Arnold"

    // Quitar
    public static let removeTitle = "¿Quitar ejercicio?"
    public static func removeMessage(exercise: String, routine: String) -> String {
        "Se eliminará \(exercise) de la rutina de \(routine). Los registros históricos se conservarán."
    }
    public static let removeConfirm = "Quitar"

    // Intercambio recíproco
    public static let reciprocalTitle = "Intercambio recíproco"
    public static func reciprocalMessage(new: String, outgoing: String, routine: String) -> String {
        "\(new) pertenece a \(routine). ¿Poner \(outgoing) en su lugar la próxima vez que hagas \(routine) (esta semana)?"
    }
    // Empezar con el entreno de hoy ya terminado
    public static func replaceTitle(_ done: String) -> String { "Ya has entrenado hoy (\(done))" }
    public static func replaceMessage(_ routine: String) -> String { "Si empiezas \(routine), sustituye al entreno de hoy." }
    public static let replaceConfirm = "Sustituir"
    /// Botones con verbo, no «Sí» y «No» (2026-10-27).
    public static func reciprocalAccept(_ routine: String) -> String { "Cambiar también en \(routine)" }
    public static let reciprocalDecline = "Ahora no"

    /// En el mensaje de la alerta de crear, que se vuelve a abrir con el nombre: un aviso quedaría
    /// debajo de la alerta.
    public static let alreadyExists = "Ya existe ese ejercicio"

    // Avisos
    public static func reciprocalScheduled(_ routine: String) -> Notice { Notice("Se aplicará en \(routine) la próxima vez", .success) }
}
