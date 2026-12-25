import Presentation
import SwiftUI
import ViewModels

/// La cabecera de la tarjeta de un ejercicio: el nombre, sus récords y el resumen.
struct ExerciseCardHeader: View {
    let card: ExerciseCard
    /// En una sola línea cada cosa (la fila encogida, que tiene la altura fija).
    var isCompact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(card.title)
                    .scaledFont(15, .semibold)
                    .foregroundStyle(card.isSkipped ? Theme.textSecondary : Theme.text)
                    .lineLimit(isCompact ? 1 : nil)
                if card.isVolumeRecord { RecordBadge(text: TodayText.volumeRecord) }
                if card.isE1RMRecord { RecordBadge(text: TodayText.e1rmRecord) }
            }
            // Lo cambiado al editar el historial, en amarillo de pendiente, como la nube, hasta la ✓
            // o la ✕.
            Text(card.subtitle)
                .scaledFont(12)
                .foregroundStyle(card.isDirty ? Theme.gold : Theme.textSecondary)
                .lineLimit(isCompact ? 1 : 2)
        }
    }
}

/// La tarjeta encogida, mientras se ordena el entreno.
struct CompactExerciseCard: View {
    let card: ExerciseCard

    var body: some View {
        ExerciseCardHeader(card: card, isCompact: true)
            .card(padding: 10, background: card.isSkipped ? Theme.skipTint : Theme.surface)
            // Los mismos márgenes a los lados que en la lista (`cardRow`).
            .padding(.horizontal, 16)
    }
}
