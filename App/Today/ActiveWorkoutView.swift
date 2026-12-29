import Domain
import Presentation
import SwiftUI
import ViewModels

/// El entreno en curso: arriba, su cabecera, con «Terminar» (y su confirmación); una fila por ejercicio, y
/// la abierta en tarjeta (acordeón); al final, añadir otro; abajo, el descanso. Manteniéndolas pulsadas se
/// arrastran para cambiar el orden, encogidas mientras tanto (`Reorderable`), menos en una casilla, que
/// abre su menú (`keepsOwnHold`), y deslizando se quitan (izquierda) o se cambian y se saltan (derecha).
struct ActiveWorkoutView: View {
    /// Lo que se pinta del modelo.
    private struct Content: Equatable {
        let header: TodayModel.WorkoutHeader
        let cards: [ExerciseCard]
    }

    @Environment(\.look) private var look
    @Environment(NavigationModel.self) private var navigation
    @Bindable var model: TodayModel
    let rest: RestModel
    @State private var reorder = ReorderModel<ExerciseID>()
    /// Lo último con el entreno en curso: al terminar, la pantalla se cierra con lo que tenía, en vez de
    /// quedarse vacía mientras se va.
    @State private var last: Content?
    /// Lo que mide una tarjeta encogida, con su hueco; crece con la letra.
    @ScaledMetric(relativeTo: .subheadline) private var compactHeight: CGFloat = 68

    private var current: Content? {
        model.workoutHeader.map { Content(header: $0, cards: model.activeCards) }
    }

    var body: some View {
        let current = self.current
        // Vacía solo si nunca ha habido entreno.
        VStack(spacing: 0) {
            if let content = current ?? last {
                header(content.header)
                list(content)
            }
        }
        .onChange(of: current, initial: true) { _, new in if let new { last = new } }
        .remembersWorkoutStart(model)
        .dayHeaderNavigation((current ?? last)?.header.title ?? "")
        // Mientras se entrena no se mira la nube; vuelve al salir.
        .hidesSyncIndicator()
        .sheet(isPresented: Binding(presentedWhile: { model.picker.content != nil }, onDismiss: { model.picker.close() })) {
            ExercisePickerSheet(model: model.picker)
        }
        .alert(model.reciprocalOffer?.title ?? "", isPresented: Binding(presentedWhile: { model.reciprocalOffer != nil }, onDismiss: { model.declineReciprocal() }), presenting: model.reciprocalOffer) { offer in
            Button(TodayText.reciprocalDecline, role: .cancel) { model.declineReciprocal() }
            Button(offer.acceptLabel) { Task { await model.acceptReciprocal(offer) } }
        } message: { offer in
            Text(offer.message)
        }
    }

    /// Cada segundo, por el tiempo.
    private func header(_ header: TodayModel.WorkoutHeader) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            DayHeader(header.title, subtitle: WorkoutText.status(elapsed: model.elapsed, exercises: header.exercises, hasRecord: header.hasRecord),
                      day: header.day, size: .small, trailing: { finishButton(header.day) })
        }
    }

    private func finishButton(_ day: RoutineTint?) -> some View {
        Button { Task { await model.requestFinish() } } label: { Text(WorkoutText.finish) }
            .buttonStyle(.dayPill(.small(isProminent: true), day))
            .accessibilityIdentifier(AccessibilityID.finishWorkout)
            // Colgado del botón: en iOS 26 el globo apunta a él. Se cierra tocando fuera.
            .confirmationDialog(TodayText.finishTitle, isPresented: Binding(presentedWhile: { model.isFinishPromptPresented }, onDismiss: { model.cancelFinish() }), titleVisibility: .visible) {
                Button(TodayText.finishConfirm) { Task { await model.confirmFinish() } }
                Button(FormText.cancel, role: .cancel) { model.cancelFinish() }
            }
    }

    private func list(_ content: Content) -> some View {
        let cards = content.cards
        let exercises = cards.map(\.exerciseID)
        return List {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                ExerciseCardView(card: card, toggle: { model.toggleCard(card.exerciseID) }, actions: actions(index),
                                 headerActions: headerActions(index), openExercise: { navigation.open(card.route) })
                    .reorderable(card.exerciseID, among: exercises, rowHeight: compactHeight, in: reorder) { source, offset in
                        await model.moveCard(from: source, toOffset: offset)
                    }
                    .cardRow()
                    // A la izquierda, quitar, como borrar en el historial. Sin `role: .destructive`:
                    // con ese rol la lista quita la fila antes de que se confirme.
                    .swipeActions(edge: .trailing) {
                        Button(card.removeLabel, systemImage: "trash") { Task { await model.requestRemoval(at: index) } }
                            .tint(Color(Palette.actionRed))
                    }
                    // A la derecha, solo las opciones: deslizar del todo no ejecuta ninguna. Sin otro
                    // ejercicio en el catálogo, cambiar no se ofrece.
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        if model.picker.canSwap {
                            Button(TodayText.swapLabel, systemImage: "arrow.left.arrow.right") { model.picker.openToSwap(at: index) }
                                .tint(Color(Palette.actionBlue))
                        }
                        Button(card.skipLabel, systemImage: card.isSkipped ? "arrow.uturn.backward" : "forward.end") {
                            Task { await model.toggleSkip(at: index) }
                        }
                        .tint(Color(Palette.actionGray))
                    }
                    // Colgado de su tarjeta: en iOS 26 el diálogo sale como globo que apunta a su vista.
                    // `presenting` le pasa el aviso a la acción: SwiftUI lo cierra antes de ejecutarla.
                    .confirmationDialog(model.removalPrompt?.title ?? "", isPresented: Binding(presentedWhile: { model.removalPrompt?.exerciseID == card.exerciseID }, onDismiss: { model.cancelRemoval() }), titleVisibility: .visible, presenting: model.removalPrompt) { prompt in
                        Button(TodayText.removeConfirm, role: .destructive) { Task { await model.confirmRemoval(prompt) } }
                        Button(FormText.cancel, role: .cancel) { model.cancelRemoval() }
                    } message: { prompt in
                        Text(prompt.message)
                    }
            }
            Button { model.picker.openToAdd() } label: {
                Text(TodayText.addExercise)
                    .scaledFont(17, .semibold)
                    .foregroundStyle(Color(look.color(content.header.day)))
                    .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum, alignment: .leading)
                    .padding(.horizontal, 12)
                    .contentShape(.rect)
            }
            .buttonStyle(DimmedButtonStyle())
            .accessibilityIdentifier(AccessibilityID.addExercise)
            .cardRow()
        }
        .listStyle(.plain)
        // Las tarjetas se abren sin animación: en una `List` la animación las descuadraba.
        .environment(\.disclosureAnimates, false)
        .screenBackground()
        .reorderLayer(reorder, items: exercises, rowHeight: compactHeight) { exercise in
            if let card = cards.first(where: { $0.exerciseID == exercise }) { CompactExerciseCard(card: card) }
        }
        .keyboardDismissal()
        // Encima del teclado cuando está abierto, y sin tapar la última fila.
        .safeAreaInset(edge: .bottom, spacing: 0) { RestBar(rest: rest, day: content.header.day) }
    }

    private func headerActions(_ index: Int) -> [HeaderAction] {
        model.cardMoves(at: index).map { move in
            HeaderAction(label: move.label) { Task { await model.moveCard(at: index, move) } }
        }
    }

    private func actions(_ index: Int) -> ExerciseCardView.CardActions {
        ExerciseCardView.CardActions(
            adjust: { parameter, direction in Task { await model.adjust(parameter, direction: direction, at: index) } },
            type: { parameter, text in model.type(parameter, text: text, at: index) },
            commit: { Task { await model.commitTyping() } },
            focusSeries: { series in model.focusSeries(series, at: index) },
            duplicateSeries: { series in Task { await model.duplicateSeries(series, at: index) } },
            removeSeries: { series in Task { await model.removeSeries(series, at: index) } },
            typeNote: { text in model.typeNote(text, at: index) }
        )
    }
}
