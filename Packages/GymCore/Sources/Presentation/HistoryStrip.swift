import Domain

/// El detalle de una sesión de la tira: el e1RM y lo hecho (peso y reps). Cualquiera de los dos
/// puede faltar (sin peso no hay e1RM; sin reps, solo el peso).
public struct BarDetail: Hashable, Sendable {
    public let e1RM: String?
    public let done: String?

    public init(e1RM: String?, done: String?) {
        self.e1RM = e1RM
        self.done = done
    }

    /// Las dos líneas del tooltip de la PWA (`buildBarTooltip`): "e1RM 84 kg" y "60 kg · 12·11·10".
    public var tooltip: String { [e1RM, done].compactMap(\.self).joined(separator: "\n") }
}

/// Una sesión de la tira: las reps hechas (la altura) y el objetivo (la raya), en 0…1 sobre la escala
/// común de la tira (`HistoryStrip.scale`), y el peso, escrito en la primera y donde cambia.
public struct StripSession: Hashable, Sendable {
    /// La altura de las reps hechas, 0…1 (0 si quedan por debajo del suelo de la escala).
    public let done: Double
    /// La altura de la raya del objetivo (series × objetivo), 0…1.
    public let target: Double
    /// La de hoy (en el Historial, la sesión que se ve).
    public let isCurrent: Bool
    /// «28 kg» en la primera sesión y en cada una con un peso distinto de la anterior; si no, `nil`.
    public let weightLabel: String?
    /// Cambia de peso respecto a la sesión anterior: lleva una separación delante.
    public let startsNewWeight: Bool
    /// Las reps del objetivo (series × objetivo), para VoiceOver.
    public let targetReps: Int
    public let detail: BarDetail
    /// PRUEBA DE DISEÑO (rama `diseno-tira`): las reps de cada serie y el objetivo de cada una.
    public var reps: [Int?] = []
    public var seriesTarget: Int = 0
    public var weightText: String = ""

    public init(done: Double, target: Double, isCurrent: Bool, weightLabel: String?, startsNewWeight: Bool, targetReps: Int, detail: BarDetail) {
        self.done = done
        self.target = target
        self.isCurrent = isCurrent
        self.weightLabel = weightLabel
        self.startsNewWeight = startsNewWeight
        self.targetReps = targetReps
        self.detail = detail
    }
}

/// Una columna de la tira.
public struct StripBar: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Hueco delante cuando hay menos de seis sesiones.
        case empty
        /// Sesión saltada: una barra fantasma en su sitio.
        case skipped
        case session(StripSession)
    }

    public let kind: Kind
    /// "1/6"; vacío en los huecos.
    public let dateLabel: String

    public init(kind: Kind, dateLabel: String) {
        self.kind = kind
        self.dateLabel = dateLabel
    }

    /// Solo las sesiones tienen detalle: un toque en una vacía o saltada cuenta como fuera.
    public var isSelectable: Bool { session != nil }

    public var isCurrent: Bool { session?.isCurrent ?? false }

    public var session: StripSession? {
        if case .session(let session) = kind { return session }
        return nil
    }

    /// El bocadillo al tocarla: el peso y las reps destacados y debajo el e1RM (las dos líneas del
    /// tooltip de la PWA, al revés). `nil` si no hay detalle.
    public var bubble: (main: String, secondary: String?)? {
        guard let detail = session?.detail else { return nil }
        if let done = detail.done { return (done, detail.e1RM) }
        return detail.e1RM.map { ($0, nil) }
    }

    /// Para VoiceOver: el detalle y el objetivo en una línea, o la fecha.
    public var accessibilityText: String {
        guard let session else { return dateLabel }
        return [session.detail.e1RM, session.detail.done, "objetivo \(session.targetReps) reps"].compactMap(\.self).joined(separator: " · ")
    }
}

/// Lo que dice la cabecera de la tira de la sesión de hoy (en el Historial, de la que se ve).
public enum StripStatus: Hashable, Sendable {
    /// Todas las series apuntadas llegan al objetivo.
    case met
    /// Las reps que faltan, sumadas sobre las series apuntadas.
    case short(Int)

    public var text: String {
        switch self {
        case .met: "Objetivo cumplido"
        case .short(1): "Falta 1 rep"
        case .short(let reps): "Faltan \(reps) reps"
        }
    }
}

/// La tira "Últimas sesiones" de un ejercicio.
public struct HistoryStripContent: Hashable, Sendable {
    /// Siempre seis columnas.
    public let bars: [StripBar]
    public let status: StripStatus?
}

/// La tira de historial de cada ejercicio: las últimas sesiones terminadas (6 semanas, 6 como mucho)
/// más la de hoy. Cada barra son las reps hechas, con una raya en el objetivo, sobre una escala común
/// recortada (decisión del usuario, 2026-12-03; en la PWA, `buildHistoryStripHtml`: la altura era el
/// e1RM y el color, si se cumplió el objetivo).
public enum HistoryStrip {
    static let columns = RecentWindow.maxSessions
    /// Reps de margen bajo la sesión más baja.
    static let floorMargin = 2.0
    /// Recorrido mínimo de la escala, en reps: así 1 rep se ve, pero no llena la barra.
    static let minimumSpan = 8.0

    /// `nil` si no hay ninguna sesión que pintar.
    public static func make(history: [Session], exercise: ExerciseID, current: ExerciseLog, anchor: LocalDate) -> HistoryStripContent? {
        struct Item { let date: LocalDate; let log: ExerciseLog; let isCurrent: Bool }
        var items = history.recentSessions(for: exercise, anchor: anchor, excluding: anchor)
            .map { Item(date: $0.date, log: $0.log, isCurrent: false) }
        let hasCurrent = current.primaryMetric > 0
        if hasCurrent { items.append(Item(date: anchor, log: current, isCurrent: true)) }
        guard !items.isEmpty else { return nil }

        let shown = Array(items.suffix(columns))
        let range = scale(shown.filter { !$0.log.skipped }.map(\.log))
        func level(_ reps: Double) -> Double {
            min(1, max(0, (reps - range.lowerBound) / (range.upperBound - range.lowerBound)))
        }

        var previousWeight: Double?
        let bars = Array(repeating: StripBar(kind: .empty, dateLabel: ""), count: columns - shown.count) + shown.map { item in
            let label = DateText.short(item.date)
            guard !item.log.skipped else { return StripBar(kind: .skipped, dateLabel: label) }
            let weight = item.log.weight
            let changes = previousWeight != weight
            var session = StripSession(done: level(Double(item.log.totalReps)), target: level(Double(targetReps(item.log))),
                                       isCurrent: item.isCurrent, weightLabel: changes ? LogText.weight(weight) : nil,
                                       startsNewWeight: changes && previousWeight != nil, targetReps: targetReps(item.log),
                                       detail: detail(item.log))
            session.reps = item.log.seriesReps
            session.seriesTarget = item.log.targetReps
            session.weightText = LogText.weight(weight)
            previousWeight = weight
            return StripBar(kind: .session(session), dateLabel: label)
        }
        return HistoryStripContent(bars: bars, status: hasCurrent ? status(current) : nil)
    }

    /// La escala de la tira, en reps: arriba, el mayor de lo hecho y de los objetivos; abajo, 2 reps
    /// por debajo de lo más bajo (hecho o raya) de las sesiones completas (una a medias no lo hunde),
    /// con un recorrido de 8 reps como poco y nunca por debajo de 0.
    public static func scale(_ logs: [ExerciseLog]) -> ClosedRange<Double> {
        var upper = logs.map { Double(max($0.totalReps, targetReps($0))) }.max() ?? 0
        // Lo más bajo de cada sesión completa, lo hecho o su raya: así la raya nunca cae bajo el suelo.
        let complete = logs.filter { $0.isComplete }.map { Double(min($0.totalReps, targetReps($0))) }
        var lower = min((complete.min() ?? upper) - floorMargin, upper - minimumSpan)
        if lower < 0 {
            lower = 0
            upper = max(upper, minimumSpan)
        }
        return lower...upper
    }

    /// Lo que dice la cabecera: cuánto falta si alguna serie apuntada se queda corta, «cumplido» si
    /// están todas y ninguna se queda corta, y nada a medias, sin nada apuntado o saltado.
    public static func status(_ log: ExerciseLog) -> StripStatus? {
        guard !log.skipped else { return nil }
        if log.repShortfall > 0 { return .short(log.repShortfall) }
        return log.isComplete ? .met : nil
    }

    /// Las reps del objetivo de una sesión: series × objetivo.
    static func targetReps(_ log: ExerciseLog) -> Int { max(0, log.series) * log.targetReps }

    /// Detalle de una barra, como la PWA (`buildBarTooltip`): "e1RM 84 kg" y "60 kg · 12·11·10".
    /// Los kilos, como en el resto de la app: con espacio y coma decimal (la PWA ponía "84kg" y
    /// "73.3kg"; cambio aprobado por el usuario, 2026-10-27).
    public static func detail(_ log: ExerciseLog) -> BarDetail {
        let reps = log.actualReps.contains { $0 != nil } ? LogText.reps(log.actualReps) : ""
        let done = [log.weight > 0 ? LogText.weight(log.weight) : "", reps].filter { !$0.isEmpty }.joined(separator: " · ")
        return BarDetail(e1RM: log.estimatedOneRepMax > 0 ? "e1RM \(LogText.weight(log.roundedEstimatedOneRepMax))" : nil,
                         done: done.isEmpty ? nil : done)
    }

    /// El detalle en las dos líneas del tooltip de la PWA (sus tests lo comprueban así).
    public static func tooltip(_ log: ExerciseLog) -> String { detail(log).tooltip }
}
