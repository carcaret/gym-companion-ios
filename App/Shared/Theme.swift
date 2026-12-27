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
    static let cardSolid = surface2
    static let input = Color(Tone(Palette.white, opacity: 0.05))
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
    static let accentSoft = accent
    /// El texto oscuro sobre el azul (los botones principales).
    static let onAccent = Color(look.ink)
    static let accentTint = accent.opacity(0.15)
    static let green = Color(look.success)
    static let greenSoft = green
    static let red = Color(look.error)
    static let redSoft = red
    static let skipTint = red.opacity(0.06)
    static let danger = red
    static let dangerTint = red.opacity(0.15)
    /// El texto de un campo con error, sobre `dangerTint`.
    static let dangerText = Color(hex: 0xFFA9A9)
    static let gold = Color(look.warning)

    // Un color, un significado (repaso de la HIG, 2026-10-28): verde es solo «sincronizado» o
    // «bien»; rojo, solo error o lo que borra.
    /// Por debajo del objetivo (antes, verde).
    static let below = Color(look.belowTarget)
    static let belowTint = below.opacity(0.14)
    /// Por encima del objetivo: el azul de cumplido, más fuerte (antes, rojo, como un error).
    static let aboveText = text
    static let aboveTint = accent.opacity(0.28)

    /// Fondos de las acciones de deslizar, con el texto blanco de iOS.
    static let actionBlue = Color(Palette.actionBlue)
    static let actionRed = Color(Palette.actionRed)
    static let actionGray = Color(Palette.actionGray)

    // Las barras de grupos de Progreso
    /// Las series indirectas, en la barra y en su leyenda: bien distintas del fondo de la barra
    /// (con 0,32 casi no se veían; 2026-11-02).
    static let indirect = accent.opacity(0.6)
    /// La franja de referencia (10–20 series por semana) dentro de cada barra y en la leyenda, y
    /// las líneas de sus límites. Las líneas, en el color del texto: en el de las barras no se
    /// distinguirían encima de ellas.
    static let referenceBandBar = accent.opacity(0.16)
    static let referenceLimit = text.opacity(0.7)
    /// La línea fina entre dos filas de una sección.
    static let separator = Color(look.line)

    // El reloj
    /// Con la muñeca bajada, todo atenuado.
    static let wristDownOpacity = 0.6
    /// Los detalles de un ejercicio saltado (el «Saltado», no).
    static let skippedOpacity = 0.45
    /// Las tarjetas de las rutinas, con las esquinas de las filas de las listas de watchOS.
    static let watchRowRadius: CGFloat = 16

    // Radios
    static let radius = CGFloat(look.cardRadius)
    static let radiusSmall = CGFloat(look.innerRadius)
    static let radiusTag = CGFloat(look.tagRadius)

    /// El color de un día; sin día, ninguno (cada vista decide el suyo).
    static func color(_ tint: RoutineTint?) -> Color? {
        tint.map { Color(look.color($0)) }
    }
}

extension Color {
    init(_ rgb: RGB) {
        self.init(red: Double(rgb.r) / 255, green: Double(rgb.g) / 255, blue: Double(rgb.b) / 255)
    }

    init(hex: UInt32) {
        self.init(RGB(hex: hex))
    }
}
