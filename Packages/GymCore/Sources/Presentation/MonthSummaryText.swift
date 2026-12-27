import Domain

/// Los textos del resumen del mes.
public enum MonthSummaryText {
    public static let title = "Resumen del mes"
    public static let increasesTitle = "Subidas de peso"
    public static let withoutWorkouts = "Sin entrenos"
    public static let emptyTitle = "Nada que resumir"
    public static let emptyMessage = "En este mes no hay ningún entreno terminado."

    public static func month(_ month: YearMonth) -> String { DateText.monthYear(month.firstDay) }

    /// "13 entrenos".
    public static func workouts(_ count: Int) -> String { count > 0 ? Plural.workouts(count) : withoutWorkouts }

    /// "13 entrenos, 2 más que en noviembre". Con el mes en curso se compara con el mismo tramo del
    /// anterior, y lo dice: "3 entrenos, 1 más que a estas alturas de noviembre".
    public static func workouts(_ summary: MonthSummary) -> String {
        let workouts = workouts(summary.workouts)
        guard summary.workouts > 0, let difference = summary.workoutsDifference else { return workouts }
        let previous = DateText.month(summary.month.adding(months: -1)).lowercased()
        let than = "que \(summary.isInProgress ? "a estas alturas de" : "en") \(previous)"
        return switch difference {
        case 0: "\(workouts), igual \(than)"
        case 1...: "\(workouts), \(difference) más \(than)"
        default: "\(workouts), \(-difference) menos \(than)"
        }
    }

    // MARK: - Subidas de peso

    /// "5 ejercicios": los que han subido.
    public static func increasesCount(_ count: Int) -> String { Plural.exercises(count) }

    /// "57,5 → 60 kg".
    public static func increase(_ increase: WeightIncrease) -> String {
        "\(LogText.kilograms(increase.from)) → \(LogText.weight(increase.to))"
    }

    /// "Press Banca, de 57,5 a 60 kilos": la fila entera, para VoiceOver.
    public static func spokenIncrease(_ increase: WeightIncrease, name: String) -> String {
        "\(name), de \(LogText.kilograms(increase.from)) a \(LogText.kilograms(increase.to)) \(increase.to == 1 ? "kilo" : "kilos")"
    }

    // MARK: - Cifras

    /// "3 récords de reps", entera o solo la etiqueta.
    public static func repRecords(_ count: Int) -> String { "\(count) \(repRecordsLabel(count))" }
    public static func repRecordsLabel(_ count: Int) -> String { "\(count == 1 ? "récord" : "récords") de reps" }

    /// "12 semanas seguidas" o, en un mes ya pasado, las que había "al acabar el mes".
    public static func weekStreak(_ weeks: Int, inProgress: Bool) -> String { "\(weeks) \(weekStreakLabel(weeks, inProgress: inProgress))" }
    public static func weekStreakLabel(_ weeks: Int, inProgress: Bool) -> String {
        HistoryText.weekStreakLabel(weeks) + (inProgress ? "" : " al acabar el mes")
    }

    // MARK: - La tarjeta de Progreso

    /// "Tu diciembre": siempre es el mes en curso o el anterior, sin el año.
    public static func card(_ month: YearMonth) -> String { "Tu \(DateText.month(month).lowercased())" }

    /// "5 subidas de peso y 3 récords de reps"; sin ninguna de las dos cosas, nada.
    public static func highlights(increases: Int, repRecords: Int) -> String? {
        var parts: [String] = []
        if increases > 0 { parts.append(increases == 1 ? "1 subida de peso" : "\(increases) subidas de peso") }
        if repRecords > 0 { parts.append(Self.repRecords(repRecords)) }
        return parts.isEmpty ? nil : parts.joined(separator: " y ")
    }
}
