/// Una sesión vista desde un ejercicio: su fecha y lo hecho con ese ejercicio.
public struct ExerciseSession: Hashable, Sendable {
    public let date: LocalDate
    public let log: ExerciseLog

    public init(date: LocalDate, log: ExerciseLog) {
        self.date = date
        self.log = log
    }
}

/// Una semana (de lunes a domingo) y la mejor sesión de un ejercicio en ella, si la hubo.
public struct WeekBucket: Hashable, Sendable {
    public let weekStart: LocalDate
    public let weekEnd: LocalDate
    public let session: ExerciseSession?
}

extension Array where Element == Session {
    /// Pone `session` en lugar de la que hay ese día; si no hay ninguna, no hace nada.
    public mutating func replace(_ session: Session) {
        guard let position = firstIndex(where: { $0.date == session.date }) else { return }
        self[position] = session
    }
}

/// La ventana de «Últimas sesiones»: lo que pinta la tira de cada ejercicio y de donde sale la
/// semilla de un ejercicio nuevo en el entreno.
public enum RecentWindow {
    public static let maxSessions = 6
    public static let weeks = 6
}

extension Collection where Element == Session {
    /// La sesión de ese día. (`getTodayEntry`.)
    public func session(on date: LocalDate) -> Session? {
        first { $0.date == date }
    }

    /// El entreno sin terminar de ese día, si lo hay.
    public func activeSession(on date: LocalDate) -> Session? {
        session(on: date).flatMap { $0.completed ? nil : $0 }
    }

    /// ¿Hay un entreno sin terminar ese día? (Mientras lo hay, la PWA no sincroniza.)
    public func isWorkoutActive(on date: LocalDate) -> Bool {
        activeSession(on: date) != nil
    }

    /// Lo hecho con un ejercicio en la sesión de ese día, por posición. (`findLog`.)
    public func log(on date: LocalDate, at index: Int) -> ExerciseLog? {
        guard let logs = session(on: date)?.logs, logs.indices.contains(index) else { return nil }
        return logs[index]
    }

    /// De la más antigua a la más reciente; las del mismo día conservan su orden.
    public func sortedChronologically() -> [Session] {
        enumerated().sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }.map(\.element)
    }

    /// De la más reciente a la más antigua; las del mismo día conservan su orden.
    public func sortedNewestFirst() -> [Session] {
        enumerated().sorted { a, b in
            a.element.date != b.element.date ? a.element.date > b.element.date : a.offset < b.offset
        }.map(\.element)
    }

    /// ¿Se terminó una sesión de esa rutina en la semana que empieza en `weekStart`?
    public func hasCompletedSession(of routine: RoutineID, inWeekStarting weekStart: LocalDate) -> Bool {
        let weekEnd = weekStart.adding(days: 6)
        return contains { $0.completed && $0.routineID == routine && (weekStart...weekEnd).contains($0.date) }
    }

    /// Sesiones terminadas del ejercicio en las últimas `weeks` semanas hasta `anchor` (la semana
    /// de `anchor` cuenta entera desde su lunes), de la más antigua a la más reciente, como mucho
    /// las `maxSessions` últimas. Son las barras de la gráfica de cada ejercicio en Hoy.
    public func recentSessions(
        for exercise: ExerciseID, anchor: LocalDate, maxSessions: Int = RecentWindow.maxSessions, weeks: Int = RecentWindow.weeks,
        excluding excluded: LocalDate? = nil
    ) -> [ExerciseSession] {
        let windowStart = anchor.weekStart.adding(days: -7 * (weeks - 1))
        let sessions = sortedChronologically().compactMap { session -> ExerciseSession? in
            guard session.completed, session.date != excluded, (windowStart...anchor).contains(session.date),
                  let log = session.log(of: exercise) else { return nil }
            return ExerciseSession(date: session.date, log: log)
        }
        return Array(sessions.suffix(maxSessions))
    }

    /// Las `limit` últimas sesiones terminadas en las que se hizo el ejercicio (sin saltarlo), de
    /// la más reciente a la más antigua, sin límite de fechas. Son las del reloj.
    public func lastSessions(for exercise: ExerciseID, excluding excluded: LocalDate? = nil, limit: Int) -> [ExerciseSession] {
        let sessions = sortedNewestFirst().lazy.compactMap { session -> ExerciseSession? in
            guard session.completed, session.date != excluded,
                  let log = session.log(of: exercise), !log.skipped else { return nil }
            return ExerciseSession(date: session.date, log: log)
        }
        return Array(sessions.prefix(limit))
    }

    /// La última sesión terminada de antes de `day` en la que se hizo el ejercicio (sin saltarlo): con la
    /// que se compara cada serie. `nil` si no la hay.
    public func previousSession(of exercise: ExerciseID, before day: LocalDate) -> ExerciseSession? {
        filter { $0.date < day }.lastSessions(for: exercise, limit: 1).first
    }

    /// Las últimas `weeks` semanas hasta la de `anchor`, de la más antigua a la actual, cada una
    /// con su sesión terminada de mayor volumen del ejercicio (a igualdad, la más reciente).
    public func weeklyBuckets(
        for exercise: ExerciseID, anchor: LocalDate, weeks: Int = 4, excluding excluded: LocalDate? = nil
    ) -> [WeekBucket] {
        let anchorWeek = anchor.weekStart
        return (0..<weeks).reversed().map { weeksAgo in
            let weekStart = anchorWeek.adding(days: -7 * weeksAgo)
            let weekEnd = weekStart.adding(days: 6)
            var best: ExerciseSession?
            for session in self where session.completed && session.date != excluded && (weekStart...weekEnd).contains(session.date) {
                guard let log = session.log(of: exercise) else { continue }
                if let current = best, log.volume < current.log.volume || (log.volume == current.log.volume && session.date <= current.date) {
                    continue
                }
                best = ExerciseSession(date: session.date, log: log)
            }
            return WeekBucket(weekStart: weekStart, weekEnd: weekEnd, session: best)
        }
    }

    /// La mejor sesión terminada (no saltada) del ejercicio en la misma ventana que pinta la gráfica
    /// (las últimas `weeks` semanas hasta `today`, sin contar `today`): más peso; a igualdad, más
    /// volumen; a igualdad, la más reciente. Es de donde sale el plan (`bestRecentSeed`) y la
    /// referencia que enseña el reloj.
    public func bestRecentSession(for exercise: ExerciseID, today: LocalDate, weeks: Int = RecentWindow.weeks) -> ExerciseSession? {
        let sessions = recentSessions(for: exercise, anchor: today, weeks: weeks, excluding: today).filter { !$0.log.skipped }
        guard var best = sessions.last else { return nil }
        for session in sessions.dropLast().reversed()
        where session.log.weight > best.log.weight || (session.log.weight == best.log.weight && session.log.volume > best.log.volume) {
            best = session
        }
        return best
    }

    /// La sesión de la que salen los valores de un ejercicio al planificar la de `today`:
    ///
    /// 1. La mejor reciente (`bestRecentSession`).
    /// 2. Si no hay ninguna (ejercicio "dormido"), la vez más reciente que se hizo, terminada o no:
    ///    la más reciente y no la de más peso, para no resucitar pesos antiguos.
    ///
    /// `nil` si nunca se hizo. La sesión de `today` nunca cuenta (es la que se está planificando).
    public func planSession(for exercise: ExerciseID, today: LocalDate? = nil, weeks: Int = RecentWindow.weeks) -> ExerciseSession? {
        if let today, let best = bestRecentSession(for: exercise, today: today, weeks: weeks) { return best }
        for session in sortedChronologically().reversed() where session.date != today {
            if let log = session.logs.first(where: { $0.exerciseID == exercise && !$0.skipped }) {
                return ExerciseSession(date: session.date, log: log)
            }
        }
        return nil
    }

    /// Lo hecho en la sesión de la que sale el plan (`planSession`), con el objetivo al día: si después
    /// se ha ido a por más reps con ese mismo peso, el de la última vez. Con 9·9·9·9 y luego
    /// 10·9·8·8 al mismo peso, toca llegar a 10 en todas, no subir (decisión del usuario, 2026-12-28).
    public func planLog(for exercise: ExerciseID, today: LocalDate? = nil, weeks: Int = RecentWindow.weeks) -> ExerciseLog? {
        guard let plan = planSession(for: exercise, today: today, weeks: weeks) else { return nil }
        var log = plan.log
        if let today {
            let latest = recentSessions(for: exercise, anchor: today, weeks: weeks, excluding: today)
                .last { $0.date > plan.date && $0.log.isDone && $0.log.weight == log.weight }
            log.targetReps = Swift.max(log.targetReps, latest?.log.targetReps ?? 0)
        }
        return log
    }

    /// Las reps que faltan para el objetivo desde la sesión de la que sale el plan de `today` (0: toca
    /// subir); `nil` si nunca se hizo o esa sesión no lo dice (`planLog`, `ExerciseLog.repsToTarget`).
    public func repsToTarget(for exercise: ExerciseID, today: LocalDate) -> Int? {
        planLog(for: exercise, today: today)?.repsToTarget
    }

    /// Con qué valores arranca un ejercicio al planificar la sesión de `today`: los de `planLog` y, si
    /// nunca se hizo, `LogSeed.defaults`.
    public func bestRecentSeed(for exercise: ExerciseID, today: LocalDate? = nil, weeks: Int = RecentWindow.weeks) -> LogSeed {
        planLog(for: exercise, today: today, weeks: weeks).map { LogSeed($0) } ?? .defaults
    }

    /// La última sesión terminada de cada ejercicio en la que se hizo (sin saltarlo), en una sola
    /// pasada por el historial.
    public func latestSessions() -> [ExerciseID: ExerciseSession] {
        var latest: [ExerciseID: ExerciseSession] = [:]
        for session in sortedChronologically() where session.completed {
            for log in session.logs where !log.skipped {
                latest[log.exerciseID] = ExerciseSession(date: session.date, log: log)
            }
        }
        return latest
    }
}

extension TrainingData {
    /// Los ejercicios antiguos: con historial y en ninguna rutina de ahora, cada uno con su última
    /// sesión. De la más reciente a la más antigua y, el mismo día, por nombre.
    public func formerExercises() -> [ExerciseSession] {
        let current = Set(routines.allExerciseIDs)
        return history.latestSessions().values.filter { !current.contains($0.log.exerciseID) }.sorted { a, b in
            a.date != b.date ? a.date > b.date : SpanishCollation.precedes(catalog.name(of: a.log.exerciseID), catalog.name(of: b.log.exerciseID))
        }
    }
}
