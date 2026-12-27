import Domain

/// Los colores de la barra de series de un grupo.
public struct GroupBarTones: Hashable, Sendable {
    public let track: Tone
    public let direct: RGB
    /// Bien distintas del fondo de la barra (con 0,32 casi no se veían; 2026-11-02).
    public let indirect: Tone
    /// La franja de referencia, detrás de las series.
    public let band: Tone
    /// Las líneas de sus límites, encima. En el color del texto: en el de las barras no se distinguirían.
    public let limit: Tone
}

// Los papeles de Progreso.
extension Look {
    public var groupBar: GroupBarTones {
        GroupBarTones(track: Tone(Palette.white, opacity: 0.05), direct: accent, indirect: Tone(accent, opacity: 0.6),
                      band: Tone(accent, opacity: 0.16), limit: Tone(text, opacity: 0.7))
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
