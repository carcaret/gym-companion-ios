import Presentation
import SwiftUI

/// "60 kg · 10·10·8" en la fila de un ejercicio, con el peso en el color de su día.
struct WeightAndReps: View {
    @Environment(\.look) private var look
    /// Sin peso, solo las reps.
    let weight: String?
    let reps: String
    let day: RoutineTint?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if let weight {
                Text(weight).scaledNumber(14, .semibold).foregroundStyle(Color(look.color(day))).fixedSize()
                Text(verbatim: "·").scaledNumber(14, .regular)
            }
            Text(reps).scaledNumber(14, .regular)
        }
        .foregroundStyle(Color(look.secondaryText))
    }
}
