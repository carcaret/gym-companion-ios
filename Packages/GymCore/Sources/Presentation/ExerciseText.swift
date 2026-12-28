import Domain

/// Lo que se elige en la ficha de un ejercicio: cómo se está ahora, o toda la historia en una medida.
public enum ExerciseTab: Hashable, Sendable {
    /// Las barras de las últimas sesiones.
    case recent
    case measure(ExerciseMeasure)
}

/// Los textos de la ficha de un ejercicio.
public enum ExerciseText {
    /// El enlace a la ficha, al final de la tarjeta abierta.
    public static let open = "Ver ficha"
    public static let recentSessions = "Últimas sesiones"
    public static let lookBackTitle = "Hace \(ProgressWindow.lookBackMonths) meses"
    public static let emptyTitle = "Aún no lo has hecho"
    public static let emptyMessage = "Cuando lo entrenes, aquí verás cómo avanza."
    /// Lo que hace tocar una sesión, para VoiceOver.
    public static let openSessionHint = "Abre la sesión"
    /// Los ejes de la gráfica.
    public static let dateAxis = "Fecha"

    // «Últimas» (decisión del usuario, 2026-12-28)
    public static func tab(_ tab: ExerciseTab) -> String {
        switch tab {
        case .recent: "Últimas"
        case .measure(let measure): Self.measure(measure)
        }
    }

    /// Lo mismo, entero para VoiceOver.
    public static func spokenTab(_ tab: ExerciseTab) -> String {
        switch tab {
        case .recent: recentSessions
        case .measure(let measure): spokenMeasure(measure)
        }
    }

    /// Lo que falta en la sesión de la que sale el plan: "Te falta 1 rep" o "Toca subir". `nil`, a medias.
    public static func plan(repsToTarget reps: Int?) -> String {
        switch reps {
        case nil: unfinished
        case 0: "Toca subir"
        case 1: "Te falta 1 rep"
        case let reps?: "Te faltan \(Plural.reps(reps))"
        }
    }

    /// Lo mismo de otra sesión, en pasado: "Faltaron 7 reps".
    public static func past(repsToTarget reps: Int?) -> String {
        switch reps {
        case nil: unfinished
        case 0: "Objetivo cumplido"
        case 1: "Faltó 1 rep"
        case let reps?: "Faltaron \(Plural.reps(reps))"
        }
    }

    private static let unfinished = "Con series sin apuntar"

    /// "32 kg · objetivo 9"; sin peso, "objetivo 9".
    public static func load(_ log: ExerciseLog) -> String {
        [log.weight > 0 ? LogText.weight(log.weight) : nil, "objetivo \(log.targetReps)"].compactMap(\.self).joined(separator: " · ")
    }

    /// De dónde sale lo que toca. `raisedTarget`: el objetivo, si después se ha ido a por más reps.
    public static func planOrigin(day: String, isLatest: Bool, raisedTarget: Int?) -> String {
        let origin = isLatest ? "Tu última vez, el \(day)." : "El plan sale de tu mejor sesión reciente, el \(day)."
        return raisedTarget.map { "\(origin) Desde entonces vas a por \($0)." } ?? origin
    }

    /// Una sesión que no es la del plan.
    public static func otherSession(day: String, isLatest: Bool) -> String {
        isLatest ? "Tu última vez, el \(day)." : "Sesión del \(day)."
    }

    /// Debajo de las reps de una serie: "cumple", "falta 1" o "faltan 3"; sin apuntar, nada.
    public static func seriesResult(_ reps: Int?, target: Int) -> String {
        guard let reps else { return "" }
        let missing = target - reps
        return missing <= 0 ? "cumple" : missing == 1 ? "falta 1" : "faltan \(missing)"
    }

    /// Lo que se elige encima de la gráfica.
    public static func measure(_ measure: ExerciseMeasure) -> String {
        switch measure {
        case .weight: "Peso"
        case .totalReps: "Reps totales"
        case .e1RM: "e1RM"
        }
    }

    /// Lo mismo, entero para VoiceOver.
    public static func spokenMeasure(_ measure: ExerciseMeasure) -> String {
        switch measure {
        case .weight: "Peso"
        case .totalReps: "Repeticiones totales"
        case .e1RM: "Máximo estimado a una repetición"
        }
    }

    /// "6 sept" o, si no es de este año, "6 sept 2025".
    public static func day(_ date: LocalDate, today: LocalDate) -> String {
        date.year == today.year ? DateText.dayMonth(date) : "\(DateText.dayMonth(date)) \(date.year)"
    }

    /// La segunda línea del bocadillo de un punto, debajo de lo hecho ese día: el día y el valor de la
    /// medida, menos el peso, que ya está arriba. "21 dic · e1RM: 70,2 kg".
    public static func bubbleDetail(_ measure: ExerciseMeasure, value: Double, day: String) -> String {
        switch measure {
        case .weight: day
        case .totalReps: "\(day) · \(amount(measure, value))"
        case .e1RM: "\(day) · \(Self.measure(measure)): \(amount(measure, value))"
        }
    }

    /// La gráfica en una frase, para VoiceOver: "Gráfica de peso: de 50 kg el 8 ene a 60 kg el 21 dic".
    public static func chart(_ measure: ExerciseMeasure, from first: Double, on firstDay: String, to last: Double, on lastDay: String) -> String {
        "\(chartName(measure)): de \(amount(measure, first)) el \(firstDay) a \(amount(measure, last)) el \(lastDay)"
    }

    /// Con una sola sesión: "Gráfica de peso: 60 kg el 21 dic".
    public static func chart(_ measure: ExerciseMeasure, only value: Double, on day: String) -> String {
        "\(chartName(measure)): \(amount(measure, value)) el \(day)"
    }

    private static func chartName(_ measure: ExerciseMeasure) -> String { "Gráfica de \(spokenMeasure(measure).lowercased())" }

    /// "60 kg" o "28 reps".
    private static func amount(_ measure: ExerciseMeasure, _ value: Double) -> String {
        switch measure {
        case .weight, .e1RM: LogText.weight(value)
        case .totalReps: Plural.reps(Int(value))
        }
    }

    // La mejor marca: la cifra en grande y esto debajo.
    public static let bestWeightLabel = "tu peso más alto"
    /// "reps con ese peso (10·10·8)"; sin peso, "reps en tu mejor sesión (10·8)".
    public static func bestRepsLabel(_ log: ExerciseLog) -> String {
        "\(log.weight > 0 ? "reps con ese peso" : "reps en tu mejor sesión") (\(LogText.reps(log.seriesReps)))"
    }

    /// Una sesión, para VoiceOver: "21 dic, 60 kg, 10, 10, 8 repeticiones, récord de peso".
    public static func spokenSession(_ log: ExerciseLog, day: String, record: RecordKind?) -> String {
        let reps = log.actualReps.compactMap { $0 }
        return [
            day,
            log.weight > 0 ? LogText.weight(log.weight) : nil,
            reps.isEmpty ? "sin repeticiones apuntadas" : "\(reps.map(String.init).joined(separator: ", ")) repeticiones",
            record.map(spokenRecord),
        ].compactMap(\.self).joined(separator: ", ")
    }

    private static func spokenRecord(_ kind: RecordKind) -> String {
        switch kind {
        case .weight: "récord de peso"
        case .reps: "récord de repeticiones"
        }
    }
}
