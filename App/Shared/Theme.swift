import Presentation
import SwiftUI

/// Los colores y los radios de las pantallas aún sin rediseñar, con sus nombres de antes: todos salen
/// del aspecto (`Look`), así que cambiarlo cambia también estas pantallas (#133). Una pantalla nueva
/// pide los suyos a `\.look`. La app va siempre en oscuro.
enum Theme {
    private static let look = Look.inUse

    // Fondos y superficies
    static let background = Color(look.background)
    static let surface = Color(look.surface)
    static let surface2 = Color(look.surface2)
    static let border = Color(look.line)
    static let borderStrong = Color(Tone(Palette.white, opacity: 0.16))

    // Texto
    static let text = Color(look.text)
    /// También lo apagado (saltado, sin datos): un gris más tenue no se leía (repaso de la HIG,
    /// 2026-10-28).
    static let textSecondary = Color(look.secondaryText)

    // Colores
    static let accent = Color(look.accent)
    /// Lo que se lee en azul.
    static let accentLight = accent
    /// El texto oscuro sobre el azul (los botones principales).
    static let onAccent = Color(look.ink)
    static let green = Color(look.success)
    static let greenSoft = green
    static let red = Color(look.error)
    static let redSoft = red
    static let skipTint = red.opacity(0.06)
    static let gold = Color(look.warning)

    // Un color, un significado (repaso de la HIG, 2026-10-28): verde es solo «sincronizado» o
    // «bien»; rojo, solo error o lo que borra.
    /// Por debajo del objetivo (antes, verde).
    static let below = Color(look.belowTarget)

    /// Fondos de las acciones de deslizar, con el texto blanco de iOS.
    static let actionBlue = Color(Palette.actionBlue)
    static let actionRed = Color(Palette.actionRed)
    static let actionGray = Color(Palette.actionGray)

    // El reloj
    /// Con la muñeca bajada, todo atenuado.
    static let wristDownOpacity = 0.6
    /// Los detalles de un ejercicio saltado (el «Saltado», no).
    static let skippedOpacity = 0.45

    // Radios
    static let radius = CGFloat(look.cardRadius)
    static let radiusSmall = CGFloat(look.innerRadius)

    /// El color de un día; sin día, ninguno (cada vista decide el suyo).
    static func color(_ tint: RoutineTint?) -> Color? {
        tint.map { Color(look.color($0)) }
    }
}

extension Color {
    init(_ rgb: RGB) {
        self.init(red: Double(rgb.r) / 255, green: Double(rgb.g) / 255, blue: Double(rgb.b) / 255)
    }
}
