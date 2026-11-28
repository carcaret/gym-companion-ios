/// Lo que dice Salud de un tramo de la noche.
public enum SleepStage: Hashable, CaseIterable, Sendable {
    /// En la cama, sin decir si dormido (lo que apunta el iPhone con el horario de sueño).
    case inBed
    /// Dormido, sin decir la fase (lo apuntado a mano, o un reloj que no las distingue).
    case asleep
    /// Sueño ligero (el «núcleo» de Salud).
    case core
    case deep
    case rem
    case awake

    /// Si es una fase del sueño: lo que da detalle a una noche.
    var isPhase: Bool {
        switch self {
        case .core, .deep, .rem: true
        default: false
        }
    }

    var isAsleep: Bool {
        switch self {
        case .asleep, .core, .deep, .rem: true
        case .inBed, .awake: false
        }
    }
}

/// Un tramo del sueño tal cual lo escribió una app (o el reloj) en Salud.
public struct SleepInterval: Hashable, Sendable {
    /// El de Salud: no cambia.
    public var id: String
    public var stage: SleepStage
    public var start: Instant
    public var end: Instant
    public var source: HealthSource

    public init(id: String, stage: SleepStage, start: Instant, end: Instant, source: HealthSource) {
        self.id = id
        self.stage = stage
        self.start = start
        self.end = end
        self.source = source
    }
}

/// El resumen de una noche: los tramos sueltos serían miles al mes. Va con el día en que te
/// despiertas. Las fases que la app no distingue, `nil` (lo apuntado a mano solo dice «dormido»).
public struct SleepNight: Hashable, Sendable {
    /// El día en que te despiertas.
    public var date: LocalDate
    /// El nombre de la app (o del reloj) que la escribió.
    public var source: String
    public var start: Instant
    public var end: Instant
    /// Todo lo dormido, con o sin fase.
    public var asleepMinutes: Int
    public var deepMinutes: Int?
    public var remMinutes: Int?
    public var coreMinutes: Int?
    public var awakeMinutes: Int?

    public init(date: LocalDate, source: String, start: Instant, end: Instant, asleepMinutes: Int, deepMinutes: Int? = nil,
                remMinutes: Int? = nil, coreMinutes: Int? = nil, awakeMinutes: Int? = nil) {
        self.date = date
        self.source = source
        self.start = start
        self.end = end
        self.asleepMinutes = asleepMinutes
        self.deepMinutes = deepMinutes
        self.remMinutes = remMinutes
        self.coreMinutes = coreMinutes
        self.awakeMinutes = awakeMinutes
    }
}

extension SleepNight {
    /// Tramos de la misma app separados por menos de esto son la misma noche (despertarse a las 3 y
    /// volver a dormirse); con más, otra (una siesta).
    public static let maximumGapSeconds = 3 * 3600

    /// Las noches de unos tramos de Salud, una por día, por orden:
    ///
    /// - Los tramos de cada app, uno detrás de otro sin huecos de más de `maximumGapSeconds`, son una
    ///   noche, que va con el día en que acaba el último. «En la cama» no cuenta: no dice si dormías.
    /// - Si un día tiene varias (dos apps, o una siesta), manda la app con más fases distintas (el
    ///   reloj, que distingue ligero, profundo y REM, sobre lo apuntado a mano) y, de ella, la noche con
    ///   más tiempo dormido; a igualdad de fases, la de más tiempo dormido.
    /// - Una noche sin nada dormido (solo despierto) no es una noche.
    static func nights(from intervals: [SleepInterval]) -> [SleepNight] {
        let sessions = sessions(of: intervals.filter { $0.stage != .inBed })
        var byDay: [LocalDate: [Session]] = [:]
        for session in sessions where session.asleepSeconds > 0 {
            byDay[session.end.localDate, default: []].append(session)
        }
        return byDay.keys.sorted().compactMap { day in
            let candidates = byDay[day]!
            // Las fases de cada app ese día: las de su noche con más.
            var phases: [String: Int] = [:]
            for session in candidates {
                phases[session.source.bundleID] = max(phases[session.source.bundleID] ?? 0, session.phaseCount)
            }
            func rank(_ session: Session) -> (phases: Int, asleep: Int) { (phases[session.source.bundleID]!, session.asleepSeconds) }
            let best = candidates.max { lhs, rhs in
                guard rank(lhs) == rank(rhs) else { return rank(lhs) < rank(rhs) }
                // A igualdad de todo, la que empieza antes y, después, por app: siempre la misma.
                return (rhs.start, rhs.source.bundleID) < (lhs.start, lhs.source.bundleID)
            }
            return best.map { SleepNight(day: day, session: $0) }
        }
    }

    /// Los tramos de una app, juntos mientras no haya un hueco de más de `maximumGapSeconds`.
    private static func sessions(of intervals: [SleepInterval]) -> [Session] {
        let sorted = intervals.sorted { ($0.start, $0.end, $0.id) < ($1.start, $1.end, $1.id) }
        var sessions: [Session] = []
        var open: [String: Int] = [:]
        for interval in sorted {
            if let index = open[interval.source.bundleID],
               interval.start.secondsSinceEpoch - sessions[index].end.secondsSinceEpoch <= maximumGapSeconds {
                sessions[index].add(interval)
            } else {
                open[interval.source.bundleID] = sessions.endIndex
                sessions.append(Session(interval))
            }
        }
        return sessions
    }

    private init(day: LocalDate, session: Session) {
        self.init(date: day, source: session.source.name, start: session.start, end: session.end,
                  asleepMinutes: Self.minutes(session.asleepSeconds), deepMinutes: session.minutes(of: .deep),
                  remMinutes: session.minutes(of: .rem), coreMinutes: session.minutes(of: .core),
                  awakeMinutes: session.minutes(of: .awake))
    }

    private static func minutes(_ seconds: Int) -> Int {
        (seconds + 30) / 60
    }

    /// Los tramos de una noche de una app.
    private struct Session {
        let source: HealthSource
        let start: Instant
        var end: Instant
        /// Lo que dura cada fase que sale, en segundos.
        var seconds: [SleepStage: Int] = [:]

        init(_ interval: SleepInterval) {
            source = interval.source
            start = interval.start
            end = interval.end
            add(interval)
        }

        /// Los tramos llegan por orden de inicio.
        mutating func add(_ interval: SleepInterval) {
            if interval.end.secondsSinceEpoch > end.secondsSinceEpoch { end = interval.end }
            seconds[interval.stage, default: 0] += max(0, interval.end.secondsSinceEpoch - interval.start.secondsSinceEpoch)
        }

        var asleepSeconds: Int { seconds.filter(\.key.isAsleep).values.reduce(0, +) }
        var phaseCount: Int { seconds.keys.filter(\.isPhase).count }

        /// `nil` si la fase no sale.
        func minutes(of stage: SleepStage) -> Int? {
            seconds[stage].map(SleepNight.minutes)
        }
    }
}
