/// Un ejercicio que ha subido de peso.
public struct WeightIncrease: Hashable, Sendable {
    public let exerciseID: ExerciseID
    public let from: Double
    public let to: Double

    public init(exerciseID: ExerciseID, from: Double, to: Double) {
        self.exerciseID = exerciseID
        self.from = from
        self.to = to
    }
}

/// Lo hecho en un mes. Solo cuentan los entrenos terminados.
public struct MonthSummary: Hashable, Sendable {
    public let month: YearMonth
    /// Si aún no ha acabado. El último día ya cuenta entero.
    public let isInProgress: Bool
    /// Las semanas que han pasado del mes, la primera entera: con el mes recién empezado, tres series no
    /// son veintiuna por semana.
    public let weeks: Double
    public let workouts: Int
    /// Los del mes anterior (con el mes en curso, solo los de su mismo tramo: el día 5, hasta el 5);
    /// `nil` si es el primer mes con historial y no hay con qué comparar.
    public let previousWorkouts: Int?
    /// Las series del mes por grupo muscular, con la misma cuenta que Progreso.
    public let groupSets: [GroupSets]
    /// Los que acaban el mes con más peso del que traían, por nombre.
    public let weightIncreases: [WeightIncrease]
    /// Los récords de reps del mes, del más antiguo al más reciente.
    public let repRecords: [ExerciseRecord]
    /// Las semanas seguidas al acabar el mes (con el mes en curso, las de hoy).
    public let weekStreak: Int

    /// Entrenos de más o de menos que en el mes anterior.
    public var workoutsDifference: Int? { previousWorkouts.map { workouts - $0 } }
}

extension TrainingData {
    /// El mes del que hablar el día `today`: el suyo o, si aún no tiene entrenos, el anterior. Sin
    /// entrenos en ninguno de los dos, el suyo.
    public func summaryMonth(on today: LocalDate) -> YearMonth {
        let current = YearMonth(of: today)
        func hasWorkouts(_ month: YearMonth) -> Bool { history.contains { $0.completed && month.contains($0.date) && $0.date <= today } }
        let previous = current.adding(months: -1)
        return !hasWorkouts(current) && hasWorkouts(previous) ? previous : current
    }

    /// El resumen de `month`, visto el día `today`.
    public func monthSummary(_ month: YearMonth, today: LocalDate) -> MonthSummary {
        let isInProgress = today < month.lastDay
        let end = isInProgress ? today : month.lastDay
        let done = history.filter { $0.completed && $0.date <= end }.sortedChronologically()
        let inMonth = done.filter { $0.date >= month.firstDay }
        let weeks = Double(max(7, month.firstDay.days(until: end) + 1)) / 7

        let previous = month.adding(months: -1)
        let previousEnd = isInProgress ? previous.firstDay.adding(days: min(end.day, previous.dayCount) - 1) : previous.lastDay
        let hasEarlier = done.contains { $0.date < month.firstDay }

        return MonthSummary(
            month: month,
            isInProgress: isInProgress,
            weeks: weeks,
            workouts: inMonth.count,
            previousWorkouts: hasEarlier ? done.count { (previous.firstDay...previousEnd).contains($0.date) } : nil,
            groupSets: groupSets(of: inMonth, weeks: weeks),
            weightIncreases: weightIncreases(in: done, since: month.firstDay),
            repRecords: done.exerciseRecords().filter { $0.kind == .reps && $0.date >= month.firstDay },
            weekStreak: history.weekStreak(today: end)
        )
    }

    /// Lo que ha subido de peso cada ejercicio desde `start`: del peso de la última vez antes de ese
    /// día (si es nuevo, del de la primera) al de la última. El que sube y vuelve a bajar no ha subido.
    /// `sessions`, por orden de fecha.
    private func weightIncreases(in sessions: [Session], since start: LocalDate) -> [WeightIncrease] {
        var before: [ExerciseID: Double] = [:]
        var after: [ExerciseID: Double] = [:]
        for session in sessions {
            for log in session.logs where log.isDone {
                if session.date < start {
                    before[log.exerciseID] = log.weight
                } else {
                    before[log.exerciseID] = before[log.exerciseID] ?? log.weight
                    after[log.exerciseID] = log.weight
                }
            }
        }
        return catalog.sortedByName(after.keys).compactMap { id in
            guard let from = before[id], let to = after[id], to > from else { return nil }
            return WeightIncrease(exerciseID: id, from: from, to: to)
        }
    }
}
