import Presentation
import SwiftUI
import ViewModels

/// La cabecera de la tarjeta de un ejercicio, que cerrada es toda la fila: la miniatura, el nombre, si es
/// récord (entrenando, la insignia; en el Historial, el trofeo) y `peso · reps`.
struct ExerciseCardHeader: View {
    @Environment(\.look) private var look
    let card: ExerciseCard
    /// En una sola línea cada cosa (la fila encogida, que tiene la altura fija).
    var isCompact = false

    var body: some View {
        HStack(spacing: 12) {
            ExerciseThumbnail(group: card.group, day: card.day)
                .saturation(card.isSkipped ? 0 : 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title)
                    .scaledFont(17, .semibold)
                    .foregroundStyle(Color(card.isSkipped ? look.secondaryText : look.text))
                    .lineLimit(isCompact ? 1 : nil)
                summary
                    .scaledFont(14)
                    .lineLimit(isCompact ? 1 : 2)
                if card.hasRecord, card.isEditable, !isCompact { RecordBadge() }
            }
            .multilineTextAlignment(.leading)
            if card.hasRecord, !card.isEditable {
                Spacer(minLength: 0)
                RecordTrophy(day: card.day)
            }
        }
    }

    /// El peso, del color del día. Lo cambiado al editar el Historial, entero en amarillo de pendiente, como
    /// la nube, hasta la ✓ o la ✕.
    private var summary: Text {
        if card.isDirty { return Text(card.subtitle).foregroundStyle(Color(look.warning)) }
        guard let weight = card.summaryWeight, !card.isSkipped else { return Text(card.subtitle).foregroundStyle(Color(look.secondaryText)) }
        let reps = Text(card.subtitle.dropFirst(weight.count)).foregroundStyle(Color(look.secondaryText))
        return Text("\(Text(weight).foregroundStyle(Color(look.color(card.day))).bold())\(reps)")
    }
}

/// La fila encogida, mientras se ordena el entreno.
struct CompactExerciseCard: View {
    @Environment(\.look) private var look
    let card: ExerciseCard

    var body: some View {
        ExerciseCardHeader(card: card, isCompact: true)
            .card(padding: 8, background: card.isSkipped ? Color(look.skippedBackground) : Color(look.surface))
            // Los mismos márgenes a los lados que en la lista (`cardRow`).
            .padding(.horizontal, 16)
    }
}
