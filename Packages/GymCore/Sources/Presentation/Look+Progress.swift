import Domain

/// Los colores de la barra de series de un grupo.
public struct GroupBarTones: Hashable, Sendable {
    public let track: Tone
    public let direct: RGB
    /// Bien distintas del fondo de la barra (con 0,32 casi no se veían; 2026-11-02).
    public let indirect: Tone
    /// El mínimo de la franja de referencia, encima. En el color del texto: en el de las barras no se
    /// distinguiría.
    public let limit: Tone
}

/// La barra de una semana de un grupo y la cifra que lleva dentro.
public struct WeekBarTones: Hashable, Sendable {
    public let fill: Tone
    public let text: RGB
}

// Los papeles de Progreso.
extension Look {
    public var groupBar: GroupBarTones {
        GroupBarTones(track: Tone(Palette.white, opacity: 0.05), direct: accent, indirect: Tone(accent, opacity: 0.6),
                      limit: Tone(text, opacity: 0.7))
    }

    /// Las series por semana de un grupo: como las reps, del color de quedarse corto si no llegan al mínimo.
    public func setsPerWeek(isBelowReference: Bool) -> RGB { isBelowReference ? belowTarget : text }

    /// La semana en curso, del color de las barras; las demás, apagadas.
    public func weekBar(isCurrent: Bool) -> WeekBarTones {
        isCurrent ? WeekBarTones(fill: Tone(accent), text: ink) : WeekBarTones(fill: Tone(accent, opacity: 0.45), text: text)
    }

    /// La barra de un ejercicio dentro de su grupo: del color de su día (gris si ya no está en ninguna
    /// rutina), y apagada si lo trabaja de forma indirecta, como en la barra del grupo.
    public func exerciseBar(_ day: RoutineTint?, isIndirect: Bool) -> Tone {
        Tone(day.map { color($0) } ?? secondaryText, opacity: isIndirect ? groupBar.indirect.opacity : 1)
    }

    /// El icono de cómo va un ejercicio: azul si progresa, dorado si está estancado y gris sin recorrido.
    public func status(_ status: ProgressStatus) -> RGB {
        switch status {
        case .progressing: accent
        case .stalled: warning
        case .noTrack: secondaryText
        }
    }
}
