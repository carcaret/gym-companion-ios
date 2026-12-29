import Domain

/// El detalle de una sesión, para VoiceOver: el e1RM y lo hecho (peso y reps). Cualquiera de los dos
/// puede faltar (sin peso no hay e1RM; sin reps, solo el peso).
public struct BarDetail: Hashable, Sendable {
    public let e1RM: String?
    public let done: String?

    public init(e1RM: String?, done: String?) {
        self.e1RM = e1RM
        self.done = done
    }
}

/// El punto del objetivo de una barra: se apoya en él, así que el hueco hasta la barra son las reps que
/// faltaron, y si la toca, se cumplió.
public struct StripTarget: Hashable, Sendable {
    /// La altura en la que se apoya, 0…1, en la escala de las barras.
    public let level: Double
    /// Alguna serie se quedó corta.
    public let isMissed: Bool

    public init(level: Double, isMissed: Bool) {
        self.level = level
        self.isMissed = isMissed
    }
}

/// Una sesión de las barras: las reps hechas, en 0…1 sobre su escala común
/// (`HistoryStrip.scale`), y el peso, escrito en la primera y donde cambia.
public struct StripSession: Hashable, Sendable {
    /// La altura de las reps hechas, 0…1 (0 si quedan por debajo del suelo de la escala).
    public let done: Double
    /// Más apagada cuanto más atrás queda su peso: 1 el de la última, 0,5 el anterior y 0,25 los demás.
    public let opacity: Double
    /// «28 kg» en la primera sesión y en cada una con un peso distinto de la anterior; si no, `nil`.
    public let weightLabel: String?
    /// Cambia de peso respecto a la sesión anterior: lleva una separación delante.
    public let startsNewWeight: Bool
    /// Las reps del objetivo (series × objetivo), para VoiceOver.
    public let targetReps: Int
    /// Solo con el peso de la última: los de antes no dicen nada de lo que toca, y al quedar tan arriba
    /// aplastaban las barras (decisión del usuario, 2026-12-28).
    public let target: StripTarget?
    public let detail: BarDetail

    public init(done: Double, opacity: Double, weightLabel: String?, startsNewWeight: Bool, targetReps: Int,
                target: StripTarget? = nil, detail: BarDetail) {
        self.done = done
        self.opacity = opacity
        self.weightLabel = weightLabel
        self.startsNewWeight = startsNewWeight
        self.targetReps = targetReps
        self.target = target
        self.detail = detail
    }
}

/// Una columna.
public struct StripBar: Hashable, Sendable {
    /// `nil` en los huecos de delante, cuando hay menos de seis sesiones.
    public let session: StripSession?
    /// "1/6"; vacío en los huecos.
    public let dateLabel: String

    public init(session: StripSession?, dateLabel: String) {
        self.session = session
        self.dateLabel = dateLabel
    }

    /// Para VoiceOver: el detalle y el objetivo en una línea.
    public var accessibilityText: String {
        guard let session else { return dateLabel }
        return [session.detail.e1RM, session.detail.done, "objetivo \(session.targetReps) reps"].compactMap(\.self).joined(separator: " · ")
    }
}

/// Las barras de «Últimas» en la ficha de un ejercicio. Cada una son las reps hechas sobre una escala común
/// recortada (decisión del usuario, 2026-12-03; en la PWA, `buildHistoryStripHtml`: la altura era el e1RM y
/// el color, si se cumplió el objetivo). Los pesos anteriores, más apagados (2026-12-27), y un punto en el
/// objetivo de los de ahora (2026-12-28). Solo están en la ficha: la tarjeta del entreno y del Historial ya
/// no las lleva (decisión del usuario, 2026-12-29).
public enum HistoryStrip {
    static let columns = RecentWindow.maxSessions
    /// Reps de margen bajo la sesión más baja.
    static let floorMargin = 2.0
    /// Recorrido mínimo de la escala, en reps: así 1 rep se ve, pero no llena la barra.
    static let minimumSpan = 8.0

    /// Las de estas sesiones, de la más antigua a la más reciente, sin las que se saltó. Solo las seis últimas.
    public static func bars(of sessions: [ExerciseSession]) -> [StripBar] {
        let shown = sessions.suffix(columns)
        let logs = shown.map(\.log)
        let currentWeight = logs.last?.weight
        let range = scale(logs, targets: logs.filter { $0.weight == currentWeight }.map(targetReps))
        func level(_ reps: Double) -> Double {
            min(1, max(0, (reps - range.lowerBound) / (range.upperBound - range.lowerBound)))
        }

        let weights = weightsByRecency(logs.map(\.weight))
        var previousWeight: Double?
        return Array(repeating: StripBar(session: nil, dateLabel: ""), count: columns - shown.count) + shown.map { item in
            let log = item.log
            let changes = previousWeight != log.weight
            let session = StripSession(done: level(Double(log.totalReps)), opacity: opacity(of: log.weight, in: weights),
                                       weightLabel: changes ? LogText.weight(log.weight) : nil,
                                       startsNewWeight: changes && previousWeight != nil, targetReps: targetReps(log),
                                       target: log.weight == currentWeight ? target(log, level: level) : nil, detail: detail(log))
            previousWeight = log.weight
            return StripBar(session: session, dateLabel: DateText.short(item.date))
        }
    }

    /// Nunca por debajo de la barra: pasarse en una serie no compensa otra, y ahí también faltan reps.
    private static func target(_ log: ExerciseLog, level: (Double) -> Double) -> StripTarget {
        StripTarget(level: level(Double(max(targetReps(log), log.totalReps))), isMissed: log.repShortfall > 0)
    }

    /// Los pesos sin repetir, del más reciente al más antiguo.
    private static func weightsByRecency(_ weights: [Double]) -> [Double] {
        weights.reversed().reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    private static func opacity(of weight: Double, in weights: [Double]) -> Double {
        switch weights.firstIndex(of: weight) {
        case 0: 1
        case 1: 0.5
        default: 0.25
        }
    }

    /// La escala de las barras, en reps: arriba, lo más alto, contando los objetivos que se marcan
    /// (`targets`); abajo, 2 reps por debajo de lo más bajo de las sesiones completas (una a medias no lo
    /// hunde), con un recorrido de 8 reps como poco y nunca por debajo de 0.
    public static func scale(_ logs: [ExerciseLog], targets: [Int] = []) -> ClosedRange<Double> {
        var upper = Double((logs.map(\.totalReps) + targets).max() ?? 0)
        let complete = logs.filter(\.isComplete).map { Double($0.totalReps) }
        var lower = min((complete.min() ?? upper) - floorMargin, upper - minimumSpan)
        if lower < 0 {
            lower = 0
            upper = max(upper, minimumSpan)
        }
        return lower...upper
    }

    /// Las reps del objetivo de una sesión: series × objetivo.
    static func targetReps(_ log: ExerciseLog) -> Int { max(0, log.series) * log.targetReps }

    /// Lo hecho en una sesión, como el tooltip de la PWA (`buildBarTooltip`): "e1RM 84 kg" y "60 kg · 12·11·10".
    /// Los kilos, como en el resto de la app: con espacio y coma decimal (la PWA ponía "84kg" y
    /// "73.3kg"; cambio aprobado por el usuario, 2026-10-27).
    static func detail(_ log: ExerciseLog) -> BarDetail {
        let reps = log.actualReps.contains { $0 != nil } ? LogText.reps(log.actualReps) : ""
        let done = [log.weight > 0 ? LogText.weight(log.weight) : "", reps].filter { !$0.isEmpty }.joined(separator: " · ")
        return BarDetail(e1RM: log.estimatedOneRepMax > 0 ? "e1RM \(LogText.weight(log.roundedEstimatedOneRepMax))" : nil,
                         done: done.isEmpty ? nil : done)
    }
}
