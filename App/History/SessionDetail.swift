import Domain
import Presentation
import SwiftUI
import ViewModels

/// Una sesión abierta (`AppRoute.session`), con su propio modelo.
struct SessionScreen: View {
    @State private var model: HistoryModel
    let sync: SyncModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: HistoryModel, sync: SyncModel) {
        _model = State(initialValue: model)
        self.sync = sync
    }

    var body: some View {
        SessionDetail(model: model, sync: sync)
    }
}

/// El detalle de una sesión, empujado sobre la lista o sobre la ficha de un ejercicio: de solo lectura.
/// «Editar» abre la sesión en una hoja (`SessionEditor`), como un contacto o un evento del Calendario (2026-10-27): la hoja
/// tapa las pestañas y la flecha, así que nada saca la sesión a medias y se pierde sin preguntar.
struct SessionDetail: View {
    @Bindable var model: HistoryModel
    let sync: SyncModel

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SessionHeader(model: model)
                SessionCards(model: model, cards: model.cards)
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            if model.isIncomplete {
                BottomActions(primary: {
                    Button { Task { await model.completeWorkout() } } label: { Text(HistoryText.completeWorkout).frame(maxWidth: .infinity) }
                        .buttonStyle(.glassPill())
                })
            }
        }
        // Deslizarla hacia abajo es cancelar: sin cambios, se cierra; con cambios, no se deja.
        .sheet(isPresented: Binding(presentedWhile: { model.isEditing }, onDismiss: { model.requestClose() })) {
            NavigationStack { SessionEditor(model: model) }
                // Lo que cuelga de la raíz queda debajo de la hoja: avisos y conflicto, aquí.
                .syncPresentation(sync)
        }
        .onChange(of: model.isEditing) { _, isEditing in sync.isSessionEditorPresented = isEditing }
        .syncToolbar {
            Button(HistoryText.edit) { model.startEditing() }
                .accessibilityIdentifier(AccessibilityID.sessionEdit)
        }
        // Se lee en su cabecera, con el día; aquí, para VoiceOver.
        .navigationTitle(model.detailTitle)
        .toolbar(removing: .title)
        // Aquí también: abierto sin haber pasado por la lista, no lo hereda de ella y salía el título
        // grande encima.
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// La cabecera del detalle: el día en su círculo, la rutina, la fecha y los récords. Es su propia vista
/// para no volver a contarlos con cada tarjeta que se abre.
private struct SessionHeader: View {
    @Environment(\.look) private var look
    let model: HistoryModel

    var body: some View {
        if let row = model.detailRow {
            HStack(spacing: 12) {
                DayCircle(row: row).accessibilityHidden(true)  // la fecha va al lado, entera
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.routine)
                        .scaledFont(20, .bold)
                        .foregroundStyle(Color(look.trainedDay(row.tint).background))
                        .accessibilityAddTraits(.isHeader)
                    Text(model.detailSubtitle).scaledFont(14).foregroundStyle(Color(look.secondaryText))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SessionTag(row: row)
            }
            .padding(.bottom, 4)
        }
    }
}

/// Las tarjetas de la sesión: de solo lectura en el detalle, editables en la hoja.
struct SessionCards: View {
    @Environment(NavigationModel.self) private var navigation
    let model: HistoryModel
    let cards: [ExerciseCard]

    var body: some View {
        ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
            ExerciseCardView(card: card, toggle: { model.toggleCard(index) }, actions: card.isEditable ? actions(index) : nil,
                             openExercise: card.isEditable ? nil : { navigation.open(card.route) })
        }
    }

    private func actions(_ index: Int) -> ExerciseCardView.CardActions {
        ExerciseCardView.CardActions(
            adjust: { parameter, direction in model.adjust(parameter, direction: direction, at: index) },
            type: { parameter, text in model.type(parameter, text: text, at: index) },
            commit: { model.commitTyping() },
            focusSeries: { series in model.focusSeries(series, at: index) },
            duplicateSeries: { series in model.duplicateSeries(series, at: index) },
            removeSeries: { series in model.removeSeries(series, at: index) }
        )
    }
}
