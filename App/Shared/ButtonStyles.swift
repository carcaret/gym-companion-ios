import Presentation
import SwiftUI

/// El botón principal dentro del contenido: una píldora de color con el texto oscuro.
struct PillButtonStyle: ButtonStyle {
    @Environment(\.look) private var look
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaledFont(15, .semibold)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .frame(minHeight: TouchTarget.minimum)  // medía 40 (repaso de la HIG, 2026-10-28)
            .foregroundStyle(Color(look.ink))
            .background(Color(look.accent), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .contentShape(.capsule)
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    static var pill: PillButtonStyle { PillButtonStyle() }
}

/// La píldora que flota sobre el contenido (el botón fijo de abajo, `BottomAction`): de cristal, como la
/// barra de pestañas que tiene debajo, teñida del color de acento y con el texto oscuro (el blanco que pone
/// iOS no gustaba, decisión del usuario, 2026-10-27). `interactive()`: al tocarla reacciona como los botones
/// de cristal de iOS. Mide como poco lo que los botones grandes de iOS (`Look.buttonHeight`) y crece con la
/// letra.
struct GlassPillButtonStyle: ButtonStyle {
    @Environment(\.look) private var look

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaledFont(15, .semibold)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .frame(minHeight: CGFloat(look.buttonHeight))
            .foregroundStyle(Color(look.ink))
            .contentShape(.capsule)
            .glassEffect(.regular.tint(Color(look.accent)).interactive(), in: .capsule)
    }
}

extension ButtonStyle where Self == GlassPillButtonStyle {
    static var glassPill: GlassPillButtonStyle { GlassPillButtonStyle() }
}

/// Una tarjeta que se toca entera (rutinas de Hoy, sesiones del Historial): mientras el dedo está
/// apoyado, se oscurece y se encoge un pelín, y abre al soltar, sin esperar a ninguna animación
/// (repaso de la HIG, 2026-10-28; antes, un círculo que nacía del dedo, el efecto de Android, y la
/// acción esperaba a que llenase la tarjeta). En una `List`, un toque muy rápido no llega a marcarse
/// como pulsado: es lo que hacen las filas de iOS. El label ya lleva su `.card()`.
struct CardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == CardButtonStyle {
    static var card: CardButtonStyle { CardButtonStyle() }
}

/// Mientras el dedo está apoyado, la cabecera se apaga un poco: Apple pide que todo botón propio se
/// vea pulsado (repaso de la HIG, 2026-10-28). Sin animación: con `.plain`, el texto volvía con un
/// fundido después de abrirse la tarjeta, un parpadeo en cada toque (vídeo del CI, 2026-10-27).
struct DimmedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(nil, value: configuration.isPressed)
    }
}
