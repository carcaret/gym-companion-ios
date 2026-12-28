import Presentation
import SwiftUI
import ViewModels

/// Una sesión de un ejercicio: el día, lo que se hizo y, si fue un récord, el trofeo.
struct ExerciseSessionRow: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    let session: ExerciseModel.SessionRow
    let day: RoutineTint?
    /// Para que lo hecho quede en columna; "21 dic 2025" ocupa dos líneas.
    @ScaledMetric(relativeTo: .subheadline) private var dayWidth: CGFloat = 58

    var body: some View {
        HStack(spacing: 11) {
            // Con letra grande, el día encima: al lado, las reps se partían.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 11))
            layout {
                Text(session.day)
                    .scaledNumber(14, .regular)
                    .foregroundStyle(Color(look.secondaryText))
                    .frame(width: typeSize.isAccessibilitySize ? nil : dayWidth, alignment: .leading)
                Text(session.summary)
                    .scaledNumber(16, .semibold)
                    .foregroundStyle(Color(look.text))
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if session.isRecord {
                Image(systemName: "trophy.fill")
                    .scaledFont(14, .semibold)
                    .foregroundStyle(Color(look.color(day)))
            }
            Image(systemName: "chevron.forward")
                .scaledFont(12, .semibold)
                .foregroundStyle(Color(look.secondaryText))
        }
        .padding(.vertical, 8)
        .frame(minHeight: 46)
        .contentShape(.rect)
    }
}
