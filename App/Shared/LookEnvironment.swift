import Foundation
import Presentation
import SwiftUI

// El aspecto (`Look`) en SwiftUI: las vistas lo leen del entorno y le piden papeles.

extension Look {
    /// El de esta app desde que arranca: el que se usa o, con `-demo`, el de `-aspecto`. El único sitio
    /// donde se elige.
    static let inUse: Look = {
        let arguments = ProcessInfo.processInfo.arguments
        let requested = LaunchArgument.demo.isPresent(in: arguments) ? LaunchArgument.look.value(in: arguments) : nil
        let look = requested.flatMap(Look.named) ?? .current
        #if os(watchOS)
        return look.onWatch
        #else
        return look
        #endif
    }()
}

extension EnvironmentValues {
    @Entry var look: Look = .inUse

    /// Si se está encima de la cabecera, donde los botones y el dibujo del cuerpo cambian de color. Lo
    /// pone `DayHeader`.
    @Entry var lookPlace: Place = .content
}

extension Color {
    init(_ rgb: RGB) {
        self.init(red: Double(rgb.r) / 255, green: Double(rgb.g) / 255, blue: Double(rgb.b) / 255)
    }

    init(_ tone: Tone) {
        self = Color(tone.rgb).opacity(tone.opacity)
    }
}
