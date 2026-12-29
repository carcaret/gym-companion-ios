import SwiftUI

/// El pulso, en pequeño: va en la fila de la hora mientras se entrena.
struct HeartRateLabel: View {
    @Environment(\.look) private var look
    let heartRate: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "heart.fill")
            Text(heartRate)
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(Color(look.error))
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// En la fila de la hora que pone watchOS, a la izquierda y tan lejos del borde como la hora del suyo:
    /// pegado, la esquina redonda lo cortaba. `height`, el margen de arriba de la pantalla.
    func inClockRow(height: CGFloat) -> some View {
        padding(.leading, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height)
    }
}
