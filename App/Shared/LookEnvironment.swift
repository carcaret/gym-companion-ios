import Presentation
import SwiftUI

// El aspecto (`Look`) en SwiftUI: las vistas lo leen del entorno y le piden papeles.

extension EnvironmentValues {
    // Sin que nadie lo ponga, el que se usa. La demo pone otro con `-aspecto`.
    #if os(watchOS)
    @Entry var look: Look = .current.onWatch
    #else
    @Entry var look: Look = .current
    #endif

    /// Si se está encima de la cabecera, donde los botones y el dibujo del cuerpo cambian de color. Lo
    /// pone `DayHeader`.
    @Entry var lookPlace: Place = .content
}

extension Color {
    init(_ tone: Tone) {
        self = Color(tone.rgb).opacity(tone.opacity)
    }
}
