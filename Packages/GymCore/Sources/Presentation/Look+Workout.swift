// Los papeles del entreno en curso.

extension Look {
    /// La barra de descanso. El relleno avanza por debajo del texto, que va siempre en el color normal:
    /// el secundario no se lee sobre él. Cumplido, toda del color del día, con la tinta.
    public func restBar(_ day: RoutineTint?, isOverdue: Bool) -> RestBarTones {
        isOverdue
            ? RestBarTones(background: surface2, fill: Tone(color(day)), text: ink, action: ButtonTones(background: Tone(ink), text: Palette.white))
            : RestBarTones(background: surface2, fill: Tone(color(day), opacity: 0.32), text: text, action: primaryButton(day, in: .content))
    }

    /// Las reps de una serie: del color del día si llega al objetivo, y del de quedarse corta si no.
    /// `nil`, sin apuntar.
    public func reps(_ day: RoutineTint?, meetsTarget: Bool?) -> RGB {
        switch meetsTarget {
        case true?: color(day)
        case false?: belowTarget
        case nil: text
        }
    }

    /// Las esquinas de la barra de descanso y de las casillas de las series.
    public var barRadius: Double { 32 }
    public var boxRadius: Double { 16 }
}

public struct RestBarTones: Hashable, Sendable {
    public let background: RGB
    /// Lo que lleva, sobre el fondo.
    public let fill: Tone
    public let text: RGB
    /// Empezar o Seguir.
    public let action: ButtonTones
}
