/// La mejor marca de un ejercicio: su peso más alto y las mejores reps totales con ese peso.
public struct PersonalBest: Hashable, Sendable {
    /// La sesión en la que se hizo (la primera, si después se ha igualado).
    public let session: ExerciseSession
    public var weight: Double { session.log.weight }
    public var totalReps: Int { session.log.totalReps }

    public init(session: ExerciseSession) {
        self.session = session
    }
}

/// Por qué una sesión es un récord en un ejercicio.
public enum RecordKind: Hashable, Sendable {
    /// Más peso que nunca.
    case weight
    /// Más reps totales que nunca con el peso más alto.
    case reps
}

/// Un récord: el día, el ejercicio y qué se superó.
public struct ExerciseRecord: Hashable, Sendable {
    public let date: LocalDate
    public let exerciseID: ExerciseID
    public let kind: RecordKind

    public init(date: LocalDate, exerciseID: ExerciseID, kind: RecordKind) {
        self.date = date
        self.exerciseID = exerciseID
        self.kind = kind
    }
}

extension ExerciseLog {
    /// Qué récord bate respecto a la mejor marca de antes: más peso, o más reps totales con el mismo.
    /// Empatar no es batir, y la primera vez (`best` es `nil`) no hay nada que batir. Lo saltado y lo
    /// que no tiene reps no cuenta.
    public func record(beating best: PersonalBest?) -> RecordKind? {
        guard let best, isDone else { return nil }
        if weight > best.weight { return .weight }
        return weight == best.weight && totalReps > best.totalReps ? .reps : nil
    }
}

extension Collection where Element == Session {
    /// La mejor marca de un ejercicio en los entrenos terminados (con `day`, solo los de antes de ese
    /// día); `nil` si no se ha hecho nunca.
    public func personalBest(of exercise: ExerciseID, before day: LocalDate? = nil) -> PersonalBest? {
        var best: PersonalBest?
        for session in sortedChronologically() where session.completed {
            if let day, session.date >= day { break }
            for log in session.logs where log.exerciseID == exercise && log.isDone && (best == nil || log.record(beating: best) != nil) {
                best = PersonalBest(session: ExerciseSession(date: session.date, log: log))
            }
        }
        return best
    }

    /// En cuántos ejercicios de `session`, terminada o no, se ha batido lo de los días anteriores.
    public func recordCount(in session: Session) -> Int {
        session.logs.count { $0.record(beating: personalBest(of: $0.exerciseID, before: session.date)) != nil }
    }

    /// Todos los récords de los entrenos terminados, del más antiguo al más reciente, en una sola
    /// pasada por el historial: quien pinta una lista de sesiones los pide una vez, no uno por fila.
    public func exerciseRecords() -> [ExerciseRecord] {
        var bests: [ExerciseID: PersonalBest] = [:]
        var records: [ExerciseRecord] = []
        for session in sortedChronologically() where session.completed {
            for log in session.logs where log.isDone {
                let best = bests[log.exerciseID]
                let kind = log.record(beating: best)
                if let kind { records.append(ExerciseRecord(date: session.date, exerciseID: log.exerciseID, kind: kind)) }
                if best == nil || kind != nil { bests[log.exerciseID] = PersonalBest(session: ExerciseSession(date: session.date, log: log)) }
            }
        }
        return records
    }
}
