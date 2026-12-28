/// Un punto de una gráfica.
public struct ChartPoint: Hashable, Sendable {
    public let date: LocalDate
    public let value: Double
    /// Sesión saltada: repite el último valor real para no romper la línea. (`_skipped`.)
    public let isCarriedForward: Bool

    public init(date: LocalDate, value: Double, isCarriedForward: Bool = false) {
        self.date = date
        self.value = value
        self.isCarriedForward = isCarriedForward
    }
}

/// La serie de un ejercicio.
public struct ExerciseSeries: Hashable, Sendable {
    public let exerciseID: ExerciseID
    public let points: [ChartPoint]
}

/// Lo que se mira de un ejercicio en la gráfica de su ficha.
public enum ExerciseMeasure: String, Hashable, Sendable, CaseIterable {
    case weight
    /// Las reps de todas las series de la sesión.
    case totalReps
    /// El 1RM estimado.
    case e1RM
}

/// Las series de cada ejercicio (1RM estimado, peso y reps totales), solo las que tienen algún punto.
/// Los ejercicios sin peso solo tienen reps.
public struct ChartSeries: Hashable, Sendable {
    public let e1RM: [ExerciseSeries]
    public let weight: [ExerciseSeries]
    public let totalReps: [ExerciseSeries]

    public subscript(measure: ExerciseMeasure) -> [ExerciseSeries] {
        switch measure {
        case .weight: weight
        case .totalReps: totalReps
        case .e1RM: e1RM
        }
    }
}

/// Ejercicios separados entre los que están en alguna rutina y el resto, cada lista por nombre.
public struct RoutineSplit: Hashable, Sendable {
    public let inRoutine: [ExerciseID]
    public let others: [ExerciseID]
}

extension Collection where Element == Session {
    /// Series de 1RM estimado (redondeado a 0,1 kg), de peso y de reps totales de cada ejercicio entre
    /// `from` y `to` (sin ellos, toda la historia). Una sesión saltada repite el último valor (si aún no
    /// lo hay, no pinta nada).
    public func chartSeries(for exercises: [ExerciseID], from: LocalDate? = nil, to: LocalDate? = nil) -> ChartSeries {
        let sessions = sortedChronologically().filter { $0.date >= (from ?? $0.date) && $0.date <= (to ?? $0.date) }
        func series(_ value: (ExerciseLog) -> Double) -> [ExerciseSeries] {
            exercises.compactMap { exercise in
                let points = sessions.points(of: exercise, value)
                return points.isEmpty ? nil : ExerciseSeries(exerciseID: exercise, points: points)
            }
        }
        return ChartSeries(e1RM: series(\.roundedEstimatedOneRepMax), weight: series(\.weight), totalReps: series { Double($0.totalReps) })
    }

    /// Toda la historia de un ejercicio en cada medida que tenga algún punto: los entrenos terminados y
    /// sin los que se saltó.
    public func evolution(of exercise: ExerciseID) -> [ExerciseMeasure: [ChartPoint]] {
        let series = filter(\.completed).chartSeries(for: [exercise])
        return ExerciseMeasure.allCases.reduce(into: [:]) { evolution, measure in
            evolution[measure] = series[measure].first?.points.filter { !$0.isCarriedForward }
        }
    }

    private func points(of exercise: ExerciseID, _ value: (ExerciseLog) -> Double) -> [ChartPoint] {
        var points: [ChartPoint] = []
        for session in self {
            guard let log = session.log(of: exercise) else { continue }
            if log.skipped {
                if let last = points.last { points.append(ChartPoint(date: session.date, value: last.value, isCarriedForward: true)) }
            } else if value(log) > 0 {
                points.append(ChartPoint(date: session.date, value: value(log)))
            }
        }
        return points
    }
}

extension TrainingData {
    /// Ejercicios hechos entre `from` y `to`, sin repetir y por nombre.
    public func exercisesTrained(from: LocalDate, to: LocalDate) -> [ExerciseID] {
        let ids = Set(history.filter { $0.date >= from && $0.date <= to }.flatMap(\.logs).map(\.exerciseID))
        return catalog.sortedByName(ids)
    }
}

extension Catalog {
    /// Separa `exercises` entre los que están en `routineExerciseIDs` y el resto, cada lista por
    /// nombre (el desplegable de Gráficas).
    public func splitByRoutine(_ exercises: [ExerciseID], routineExerciseIDs: some Sequence<ExerciseID>) -> RoutineSplit {
        let inRoutines = Set(routineExerciseIDs)
        return RoutineSplit(inRoutine: sortedByName(exercises.filter(inRoutines.contains)),
                            others: sortedByName(exercises.filter { !inRoutines.contains($0) }))
    }
}
