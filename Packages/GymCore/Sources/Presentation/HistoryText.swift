import Domain

/// Los textos del Historial. Salen de la PWA (`views/historial.js`), con los cambios que anota cada uno.
public enum HistoryText {
    public static let title = "Historial"
    public static let empty = "No hay sesiones registradas"
    /// El siguiente paso, debajo (repaso de la HIG, 2026-10-28).
    public static let emptyMessage = "Cuando termines un entreno, saldrá aquí."
    public static let incomplete = "Incompleto"
    public static let completeWorkout = "Completar entreno"
    // Editar una sesión (2026-10-27)
    public static let edit = "Editar"
    public static let discardTitle = "Los cambios en esta sesión se perderán."
    /// La sesión cambió por otro lado mientras se editaba (el entreno en curso, otra rutina hoy,
    /// lo bajado de GitHub): la ✓ no la pisa.
    public static let changedWhileEditing = Notice("La sesión ha cambiado mientras la editabas. Vuelve a editarla.", .warning)

    /// "Press Banca, Curl Bíceps y 3 más" (los dos primeros): la fila, más corta, del rediseño
    /// (2026-12-27).
    public static func shortSummary(_ names: [String]) -> String {
        guard !names.isEmpty else { return Plural.noExercises }
        let preview = names.prefix(2).joined(separator: ", ")
        return names.count > 2 ? "\(preview) y \(names.count - 2) más" : preview
    }

    /// "2 récords"; sin ninguno, nada.
    public static func records(_ count: Int) -> String? { count > 0 ? Plural.records(count) : nil }

    /// "12 semanas seguidas". La ficha pinta el número en grande y la etiqueta debajo; VoiceOver lee
    /// la frase entera.
    public static func weekStreak(_ weeks: Int) -> String { "\(weeks) \(weekStreakLabel(weeks))" }
    public static func weekStreakLabel(_ weeks: Int) -> String { weeks == 1 ? "semana seguida" : "semanas seguidas" }

    /// "98 entrenos en 2026", entera o solo la etiqueta.
    public static func workouts(_ count: Int, inYear year: Int) -> String { "\(count) \(workoutsLabel(count, inYear: year))" }
    public static func workoutsLabel(_ count: Int, inYear year: Int) -> String { "\(count == 1 ? "entreno" : "entrenos") en \(year)" }

    // El calendario (rediseño, 2026-12-27)
    public static let weekdayInitials = ["L", "M", "X", "J", "V", "S", "D"]
    public static let monthSpan = "Mes"
    public static let yearSpan = "Año"
    public static let previousMonth = "Mes anterior"
    public static let nextMonth = "Mes siguiente"
    public static let previousYear = "Año anterior"
    public static let nextYear = "Año siguiente"
    public static let today = "Hoy"
    /// "14 de diciembre, Día 1": un día entrenado, para VoiceOver.
    public static func trainedDay(_ date: LocalDate, routine: String) -> String { "\(DateText.dayOfMonth(date)), \(routine)" }
    /// "Diciembre, 10 entrenos": un mes del año, para VoiceOver.
    public static func month(_ month: YearMonth, workouts: Int) -> String { "\(DateText.month(month)), \(Self.workouts(workouts))" }
    /// "10 entrenos": los de un mes.
    public static func workouts(_ count: Int) -> String { Plural.workouts(count) }

    /// El detalle de una sesión: la rutina de título y la fecha larga debajo, de subtítulo («lun, 8
    /// ene 2024»); en una sola línea se cortaba (decisión del usuario, 2026-10-27). Hasta
    /// un mes, también cuánto hace, que antes decía la fila de la lista: "lun, 8 ene 2024 · Hace 3 días".
    public static func detailSubtitle(_ date: LocalDate, today: LocalDate) -> String {
        [DateText.long(date), DateText.relative(date, today: today)].compactMap(\.self).joined(separator: " · ")
    }

    public static let deleteTitle = "¿Borrar entreno?"
    /// Con `fromFitness`, también el entreno que guardó el reloj en Salud.
    public static func deleteMessage(_ date: LocalDate, fromFitness: Bool = false) -> String {
        let message = "Se eliminará el entreno del \(DateText.long(date)). Esta acción no se puede deshacer."
        return fromFitness ? message + " También se borra de Fitness." : message
    }
    /// La sesión ya está borrada; el entreno de Fitness, no.
    public static let fitnessDeleteFailed = Notice("No se ha podido borrar el entreno de Fitness. Bórralo desde la app Fitness.", .error)
    /// La acción de deslizar la fila.
    public static let deleteConfirm = "Borrar"
    /// El botón del globo que lo confirma (repaso de la HIG, 2026-10-28).
    public static let deleteSession = "Borrar entreno"
}
