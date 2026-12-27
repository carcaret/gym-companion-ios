import Domain

/// Lo que dice VoiceOver en la tarjeta de un ejercicio (2026-10-27): el nombre de cada parámetro,
/// qué sube o baja cada botón y cómo va cada serie. Lo que se ve son iconos y números.
public enum CardAccessibilityText {
    /// Lo que se abre y se cierra (`CardDisclosure`).
    public static let expanded = "Desplegado"
    public static let collapsed = "Plegado"

    /// Ordenar el entreno sin arrastrar: acciones de la cabecera de la tarjeta.
    public static let moveUp = "Subir ejercicio"
    public static let moveDown = "Bajar ejercicio"

    public static func name(_ parameter: LogParameter) -> String {
        switch parameter {
        case .weight: "Peso"
        case .reps(let index): seriesLabel(index)
        }
    }

    public static func increase(_ parameter: LogParameter) -> String { "Subir \(name(parameter).lowercased())" }
    public static func decrease(_ parameter: LogParameter) -> String { "Bajar \(name(parameter).lowercased())" }

    /// «62,5 kilos»: el peso con su unidad entera.
    public static func weight(_ text: String, hasError: Bool) -> String {
        value("\(text) kilos", hasError: hasError)
    }

    /// La nota fija; sin ella, lo que se lee es `WorkoutText.addNote`.
    public static let note = "Nota"

    static func value(_ text: String, hasError: Bool) -> String {
        hasError ? "\(text), con error" : text
    }

    public static func seriesLabel(_ index: Int) -> String { "Serie \(index + 1)" }

    /// `previous`: las reps de la vez anterior, «antes 9» (`TodayText.previousReps`).
    public static func seriesValue(_ reps: Int?, target: Int, previous: String? = nil, hasError: Bool) -> String {
        let text = reps.map { reps in
            let count = reps == 1 ? "1 repetición" : "\(reps) repeticiones"
            return "\(count), \(RepOutcome(reps: reps, target: target).meetsTarget ? "objetivo cumplido" : "por debajo del objetivo")"
        } ?? "Sin completar"
        return value([text, previous].compactMap(\.self).joined(separator: ", "), hasError: hasError)
    }
}
