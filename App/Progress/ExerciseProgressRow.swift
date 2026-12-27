import Domain
import Presentation
import SwiftUI
import ViewModels

/// Cómo va un ejercicio (`.stats-row`), una fila que abre su ficha (#137; antes se desplegaba): debajo
/// del nombre, el icono de su estado (azul y flecha si progresa, dorado e igual si está estancado, gris
/// sin recorrido) y la frase; en los estancados, qué cambió desde el récord.
struct ExerciseProgressRow: View {
    @Environment(\.look) private var look
    let row: ProgressModel.ExerciseRow

    var body: some View {
        ExerciseLinkRow(route: row.route, name: row.name, group: row.group, day: row.day, value: row.weight,
                        isMuted: row.status == .noTrack) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: symbol)
                    .scaledFont(11, .bold)
                    .foregroundStyle(Color(look.status(row.status)))
                    .accessibilityHidden(true)
                Text(row.phrase).scaledFont(13).foregroundStyle(Color(look.secondaryText))
            }
            if let setsChange = row.setsChange {
                // Más clara que la frase: es el dato nuevo (#112).
                Text(setsChange).scaledFont(13).foregroundStyle(Color(look.text))
            }
        }
        .accessibilityIdentifier(AccessibilityID.statsRow(row.exerciseID.rawValue))
    }

    private var symbol: String {
        switch row.status {
        case .progressing: "arrow.up.right"
        case .stalled: "equal"
        case .noTrack: "minus"
        }
    }
}
