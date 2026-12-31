/// El aspecto de la app (#130): los colores, los radios y los altos que distinguen un estilo de otro.
/// Cambiar de estilo es cambiar `Look.current`. Las pantallas piden papeles («fondo de la cabecera»,
/// «botón principal») según el día, nunca un color ni un radio, y no preguntan qué aspecto hay.
///
/// En las apps llega por el entorno (`\.look`).
public struct Look: Hashable, Sendable {
    /// El que se usa (decisión del usuario, 2026-12-27). Al cambiarlo, el color de acento de los Assets
    /// (`AccentColor`) pasa a su `accent`: lo vigila `LookTests`.
    public static let current = Look.sobrio

    public static let sobrio = Look(
        name: "sobrio",
        background: RGB(hex: 0x0F0F11), surface: RGB(hex: 0x181A20), surface2: RGB(hex: 0x22252E),
        text: RGB(hex: 0xDCDCDC), secondaryText: RGB(hex: 0x9A9A9D),
        days: DayColors(day1: RGB(hex: 0x7AAEE0), day2: RGB(hex: 0x7FCAB1), day3: RGB(hex: 0xCABE7A)),
        header: .surface
    )

    /// El otro aspecto del prototipo, preparado y sin usar: la cabecera, del color del día.
    public static let colorDelDia = Look(
        name: "colorDelDia",
        background: RGB(hex: 0x0D0E11), surface: RGB(hex: 0x191B21), surface2: RGB(hex: 0x262932),
        text: RGB(hex: 0xF3F4F6), secondaryText: RGB(hex: 0xA4A8B3),
        days: .vivid,
        header: .day
    )

    public static let all = [sobrio, colorDelDia]

    /// El del argumento de arranque `-aspecto`.
    public static func named(_ name: String) -> Look? { all.first { $0.name == name } }

    public let name: String

    // Fondos
    public private(set) var background: RGB
    /// Las tarjetas.
    public let surface: RGB
    /// Lo que va dentro de una tarjeta.
    public let surface2: RGB
    /// Los fondos sobre los que va texto.
    public var backgrounds: [RGB] { [background, surface, surface2] }

    // Texto y líneas
    public let text: RGB
    public let secondaryText: RGB
    /// Las reps que no llegan al objetivo.
    public let belowTarget = RGB(hex: 0xFFA07A)
    /// Algo que ha ido bien o está al día.
    public let success = Palette.success
    /// Algo pendiente o por revisar.
    public let warning = Palette.warning
    /// Un error, o lo que borra.
    public let error = Palette.error
    public let line = Tone(Palette.white, opacity: 0.09)
    /// La que separa las barras de sesiones de distinto peso.
    public let strongLine = Tone(Palette.white, opacity: 0.16)
    /// El fondo de la tarjeta de un ejercicio saltado.
    public var skippedBackground: Tone { Tone(error, opacity: 0.06) }
    /// El texto sobre el color del día.
    public let ink = RGB(hex: 0x0A0D14)
    public var secondaryInk: Tone { Tone(ink, opacity: 0.77) }

    /// Lo que se toca o destaca sin ser de ningún día (enlaces, barras, la acción principal).
    public var accent: RGB { days.day1 }

    // Formas
    public let cardRadius = 26.0
    /// Lo que va dentro de una tarjeta (un bocadillo, un campo).
    public let innerRadius = 10.0
    public let tagRadius = 6.0
    /// Las esquinas de abajo de la cabecera.
    public let headerRadius = 30.0
    /// El alto mínimo del botón principal y del secundario; el pequeño se ve menor, pero su zona de
    /// toque no baja de `TouchTarget.minimum`.
    public let buttonHeight = 50.0
    public let smallButtonHeight = 38.0
    /// El lado de la miniatura de un ejercicio.
    public let thumbnailSide = 46.0
    /// El de la cabecera de una pantalla, algo mayor: lo que miden el nombre y su línea de debajo.
    public let headerThumbnailSide = 56.0

    private var days: DayColors
    private let header: HeaderStyle

    private enum HeaderStyle { case surface, day }

    private init(name: String, background: RGB, surface: RGB, surface2: RGB, text: RGB, secondaryText: RGB, days: DayColors, header: HeaderStyle) {
        self.name = name
        self.background = background
        self.surface = surface
        self.surface2 = surface2
        self.text = text
        self.secondaryText = secondaryText
        self.days = days
        self.header = header
    }

    /// El mismo aspecto en el reloj: sobre negro y con los días más vivos, que se leen de un vistazo.
    public var onWatch: Look {
        var look = self
        look.background = RGB(hex: 0x000000)
        look.days = .vivid
        return look
    }
}

// Los papeles que dependen del día. Sin día (`nil`), neutros.
extension Look {
    /// El color del día en lo que se lee o se toca; sin día, el del texto.
    public func color(_ day: RoutineTint?) -> RGB {
        day.map { days[$0] } ?? text
    }

    public func headerBackground(_ day: RoutineTint?) -> RGB {
        isHeaderColored(day) ? color(day) : surface
    }

    public func headerTitle(_ day: RoutineTint?) -> RGB {
        isHeaderColored(day) ? ink : color(day)
    }

    public func headerSubtitle(_ day: RoutineTint?) -> Tone {
        isHeaderColored(day) ? secondaryInk : Tone(secondaryText)
    }

    /// La hora y la batería, encima de la cabecera.
    public func statusBar(_ day: RoutineTint?) -> StatusBarTone {
        isHeaderColored(day) ? .dark : .light
    }

    /// El botón principal y la opción elegida.
    public func primaryButton(_ day: RoutineTint?, in place: Place) -> ButtonTones {
        place == .header && isHeaderColored(day)
            ? ButtonTones(background: Tone(ink), text: Palette.white)
            : ButtonTones(background: Tone(color(day)), text: ink)
    }

    /// El botón secundario y las opciones sin elegir (en la cabecera, sus chips).
    public func secondaryButton(_ day: RoutineTint?, in place: Place) -> ButtonTones {
        switch place {
        case .content: ButtonTones(background: Tone(surface2), text: text)
        case .header:
            ButtonTones(background: isHeaderColored(day) ? Tone(ink, opacity: 0.14) : Tone(Palette.white, opacity: 0.08), text: headerTitle(day))
        }
    }

    /// El dibujo del cuerpo: en la cabecera, todo con el color del título.
    public func figure(_ day: RoutineTint?, in place: Place) -> FigureTones {
        let highlight = place == .header ? headerTitle(day) : color(day)
        let base = place == .header ? highlight : RGB(hex: 0x8B92A3)
        return FigureTones(highlight: highlight, silhouette: Tone(base, opacity: 0.42), muscle: Tone(base, opacity: 0.3))
    }

    private func isHeaderColored(_ day: RoutineTint?) -> Bool { header == .day && day != nil }
}

/// Dónde se pinta algo: hay papeles que cambian encima de la cabecera.
public enum Place: Hashable, Sendable {
    case content, header
}

public enum StatusBarTone: Hashable, Sendable {
    case light, dark
}

/// Un color con su opacidad sobre lo que tenga debajo.
public struct Tone: Hashable, Sendable {
    public let rgb: RGB
    public let opacity: Double

    public init(_ rgb: RGB, opacity: Double = 1) {
        self.rgb = rgb
        self.opacity = opacity
    }
}

public struct ButtonTones: Hashable, Sendable {
    public let background: Tone
    public let text: RGB

    public init(background: Tone, text: RGB) {
        self.background = background
        self.text = text
    }
}

public struct FigureTones: Hashable, Sendable {
    /// Los grupos que se resaltan.
    public let highlight: RGB
    public let silhouette: Tone
    /// Los músculos sin resaltar.
    public let muscle: Tone
}

/// El color de cada día.
struct DayColors: Hashable, Sendable {
    let day1: RGB
    let day2: RGB
    let day3: RGB

    /// Los del reloj y los de «Color del día».
    static let vivid = DayColors(day1: RGB(hex: 0x6FA8FF), day2: RGB(hex: 0x3ECF9A), day3: RGB(hex: 0xF3C94B))

    subscript(day: RoutineTint) -> RGB {
        switch day {
        case .day1: day1
        case .day2: day2
        case .day3: day3
        }
    }
}
