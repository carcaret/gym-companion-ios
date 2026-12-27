extension ExerciseLog {
    /// Media de reps de las series rellenadas (0 si no hay ninguna). Sin lista de reps, el objetivo.
    /// (En la PWA las series vacías contaban como 0 y bajaban la media de un entreno a medias.)
    public var averageReps: Double {
        guard !actualReps.isEmpty else { return Double(targetReps) }
        let filled = actualReps.compactMap { $0 }
        guard !filled.isEmpty else { return 0 }
        return Double(filled.reduce(0, +)) / Double(filled.count)
    }

    /// kg · series · reps medias; sin peso, series · reps medias.
    public var volume: Double {
        weight > 0 ? weight * Double(series) * averageReps : Double(series) * averageReps
    }

    /// El 1RM estimado a 0,1 kg, como lo enseñan las gráficas y el bocadillo.
    public var roundedEstimatedOneRepMax: Double { jsRound(estimatedOneRepMax * 10) / 10 }

    /// 1RM estimado (Epley) de la mejor serie: peso · (1 + reps/30). Solo cuentan series de 1 a 30
    /// reps (fuera de ahí la fórmula no es fiable); sin reps hechas, el objetivo. Sin peso, 0.
    public var estimatedOneRepMax: Double {
        guard weight > 0 else { return 0 }
        let reps: [Int?] = actualReps.isEmpty ? [targetReps] : actualReps
        return reps.compactMap { $0 }.filter { (1...30).contains($0) }
            .map { weight * (1 + Double($0) / 30) }.max() ?? 0
    }

    /// Reps que faltaron para el objetivo, sumadas sobre las series rellenadas (las vacías no
    /// cuentan: entreno en curso). Superar el objetivo en una serie no compensa otra.
    public var repShortfall: Int {
        actualReps.compactMap { $0 }.reduce(0) { $0 + Swift.max(0, targetReps - $1) }
    }

    /// Lo que falta para que todas las series lleguen al objetivo: las reps que faltan en las
    /// apuntadas (`repShortfall`); 0 si están todas y llegan, y toca subir. `nil` si no dice nada:
    /// saltado, sin nada apuntado, o a medias sin ninguna serie corta.
    public var repsToTarget: Int? {
        guard !skipped else { return nil }
        if repShortfall > 0 { return repShortfall }
        return isComplete ? 0 : nil
    }

    /// Hecho de verdad: sin saltar y con alguna rep apuntada.
    var isDone: Bool { !skipped && totalReps > 0 }

    /// La métrica con la que se compara una sesión con otra: el 1RM estimado si hay peso; sin
    /// peso, el volumen (en reps). (`getPrimaryMetric` en la PWA.)
    public var primaryMetric: Double {
        estimatedOneRepMax > 0 ? estimatedOneRepMax : volume
    }

    /// Todas las series apuntadas (y al menos una serie): la sesión ya dice lo que dio de sí.
    public var isComplete: Bool {
        series > 0 && seriesReps.allSatisfy { $0 != nil }
    }

    /// Reps realmente hechas, sumando las series rellenadas.
    public var totalReps: Int {
        actualReps.compactMap { $0 }.reduce(0, +)
    }

    /// ¿Bate esta sesión los máximos de volumen y de 1RM estimado de `history`? Hace falta alguna
    /// serie rellenada y superarlos estrictamente.
    public func records(against history: some Collection<Session>) -> Records {
        let previous = history.maxMetrics(for: exerciseID)
        let hasReps = actualReps.contains { $0 != nil }
        return Records(
            isVolumeRecord: hasReps && volume > 0 && volume > previous.volume,
            isE1RMRecord: hasReps && estimatedOneRepMax > 0 && estimatedOneRepMax > previous.estimatedOneRepMax
        )
    }
}

public struct Records: Hashable, Sendable {
    public let isVolumeRecord: Bool
    public let isE1RMRecord: Bool
}

/// Máximos históricos de un ejercicio.
public struct MaxMetrics: Hashable, Sendable {
    public let volume: Double
    public let estimatedOneRepMax: Double
}

extension Collection where Element == Session {
    /// Máximos de volumen y de 1RM estimado de un ejercicio, sin contar las sesiones saltadas.
    public func maxMetrics(for exercise: ExerciseID) -> MaxMetrics {
        let logs = flatMap(\.logs).filter { $0.exerciseID == exercise && !$0.skipped }
        return MaxMetrics(volume: logs.map(\.volume).max() ?? 0,
                          estimatedOneRepMax: logs.map(\.estimatedOneRepMax).max() ?? 0)
    }
}
