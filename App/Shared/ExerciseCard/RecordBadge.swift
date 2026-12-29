import Presentation
import SwiftUI

/// Récord en el ejercicio, entrenando (ya hecho, `RecordTrophy`): más peso que nunca, o más reps con el peso más alto.
struct RecordBadge: View {
    @Environment(\.look) private var look

    var body: some View {
        TagLabel(text: WorkoutText.record, systemImage: "trophy.fill")
            .scaledFont(11, .bold)
            .foregroundStyle(Color(look.warning))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Color(look.warning).opacity(0.1), in: .capsule)
            .fixedSize()
    }
}
