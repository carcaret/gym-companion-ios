import Presentation
import SwiftUI

/// Que una sesión fue récord en un ejercicio, donde ya está hecha (el Historial y la ficha): solo el
/// trofeo, del color del día. Entrenando es `RecordBadge`, con su palabra.
struct RecordTrophy: View {
    @Environment(\.look) private var look
    let day: RoutineTint?

    var body: some View {
        Image(systemName: "trophy.fill")
            .scaledFont(14, .semibold)
            .foregroundStyle(Color(look.color(day)))
            .accessibilityLabel(WorkoutText.record)
    }
}
