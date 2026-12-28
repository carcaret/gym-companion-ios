/// Por qué un ejercicio no se puede dar por terminado.
public enum LogValidationError: Hashable, Sendable {
    case negativeWeight
    case invalidSeries
    case invalidTargetReps
    /// Serie sin rellenar.
    case missingRep(index: Int)
    /// Serie con reps negativas.
    case invalidRep(index: Int)

    /// La serie afectada, si el error es de una serie.
    public var repIndex: Int? {
        switch self {
        case .missingRep(let index), .invalidRep(let index): index
        default: nil
        }
    }

    /// El mismo error con las series cambiadas de sitio (al duplicar o quitar una): `position` da el nuevo
    /// de cada una, o `nil` si ya no está.
    public func moved(to position: (Int) -> Int?) -> LogValidationError? {
        switch self {
        case .missingRep(let index): position(index).map { .missingRep(index: $0) }
        case .invalidRep(let index): position(index).map { .invalidRep(index: $0) }
        case .negativeWeight, .invalidSeries, .invalidTargetReps: self
        }
    }
}

extension ExerciseLog {
    /// Errores en el orden de la PWA: peso, series, objetivo y cada serie.
    public var validationErrors: [LogValidationError] {
        var errors: [LogValidationError] = []
        if weight < 0 { errors.append(.negativeWeight) }
        if series < 1 { errors.append(.invalidSeries) }
        if targetReps < 1 { errors.append(.invalidTargetReps) }
        for index in 0..<max(0, series) {
            guard let reps = rep(at: index) else {
                errors.append(.missingRep(index: index))
                continue
            }
            if reps < 0 { errors.append(.invalidRep(index: index)) }
        }
        return errors
    }
}

/// Resultado de validar una sesión: los errores de cada ejercicio, por su posición.
public struct SessionValidation: Hashable, Sendable {
    public let errorsByLog: [Int: [LogValidationError]]

    public var isValid: Bool { errorsByLog.isEmpty }
}

extension Session {
    /// Los ejercicios saltados no se validan.
    public var validation: SessionValidation { logs.validation }
}

extension Array where Element == ExerciseLog {
    /// Los errores de cada log, por su posición; los ejercicios saltados no se validan.
    public var validation: SessionValidation {
        var errors: [Int: [LogValidationError]] = [:]
        for (index, log) in enumerated() where !log.skipped {
            let logErrors = log.validationErrors
            if !logErrors.isEmpty { errors[index] = logErrors }
        }
        return SessionValidation(errorsByLog: errors)
    }
}
