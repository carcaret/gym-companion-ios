import Domain
import Presentation
import SwiftUI
import ViewModels

/// Un ejercicio: cerrado, una fila; abierto, una tarjeta con la nota, el peso, las series, un solo − / + y
/// la tira de las últimas sesiones. En el historial sin editar es de solo lectura; en el entreno y al
/// editar el historial, `actions` trae lo que se puede editar en ella (cambiarla, saltarla y quitarla son
/// gestos de la lista del entreno).
struct ExerciseCardView: View {
    @Environment(\.look) private var look
    let card: ExerciseCard
    let toggle: () -> Void
    var actions: CardActions?
    /// Lo que VoiceOver ofrece en la cabecera (ordenar sin arrastrar).
    var headerActions: [HeaderAction] = []
    /// «Ver ficha». `nil` donde no se puede empujar nada (la hoja que edita una sesión).
    var openExercise: (() -> Void)?

    struct CardActions {
        let adjust: (LogParameter, Int) -> Void
        /// Lo que se va tecleando (`TypedValue`) y salir del campo, que lo aplica.
        let type: (LogParameter, String) -> Void
        let commit: () -> Void
        /// Elegir una serie, o soltarla si ya lo estaba.
        let focusSeries: (Int) -> Void
        let duplicateSeries: (Int) -> Void
        let removeSeries: (Int) -> Void
        /// La nota fija. `nil` al editar el historial: es del ejercicio, no de aquella sesión.
        var typeNote: ((String) -> Void)?
    }

    var body: some View {
        // El identificador, en el botón de la cabecera: puesto en toda la tarjeta pisaba el de cada
        // control de dentro (`weight-plus`, `series-0`…; `.xcresult` del CI, 2026-10-27).
        CardDisclosure(isExpanded: card.isOpen, identifier: AccessibilityID.card(card.exerciseID.rawValue),
                       headerActions: headerActions, toggle: toggle) {
            ExerciseCardHeader(card: card)
        } content: {
            content
                .padding(.top, 6)
                // Saltada: el contenido se apaga para no competir (`.card.is-skipped` de la PWA).
                .saturation(card.isSkipped ? 0.15 : 1)
                .opacity(card.isSkipped ? 0.7 : 1)
        }
        // El mismo margen abierta y cerrada: al abrirla, la cabecera no se mueve.
        .card(padding: 12, background: background)
    }

    private var background: Color {
        if card.isSkipped { return Color(look.skippedBackground) }
        return card.isOpen ? Color(look.surface) : .clear
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let typeNote = actions?.typeNote, let commit = actions?.commit {
                NoteField(note: card.note, type: typeNote, commit: commit)
            }
            WeightView(card: card, actions: actions)
            SeriesBoxes(card: card, actions: actions)
            if let previousSeries = card.previousSeries {
                Text(previousSeries).scaledFont(13).foregroundStyle(Color(look.secondaryText))
            }
            if let actions {
                StepperButtons(parameter: card.selected, adjust: actions.adjust)
            }
            if let strip = card.strip {
                HistoryStripView(strip: strip, day: card.day).padding(.top, 4)
            }
            if let openExercise {
                exerciseLink(openExercise)
            }
        }
    }

    /// Un botón y no un `NavigationLink`: en una fila de `List` (el entreno), un enlace hace suya toda la
    /// fila y le pone otra flecha.
    private func exerciseLink(_ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 4) {
                Text(ExerciseText.open).scaledFont(15, .semibold)
                Image(systemName: "chevron.right").scaledFont(12, .semibold).accessibilityHidden(true)
            }
            .foregroundStyle(Color(look.color(card.day)))
            .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .accessibilityIdentifier(AccessibilityID.openExercise)
    }
}
