import Domain
import Presentation
import SwiftUI
import ViewModels

/// Las casillas de las series, a lo ancho y todas iguales. Hasta seis en una fila; con más, o con letra
/// grande, en varias.
struct SeriesBoxes: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let card: ExerciseCard
    let actions: ExerciseCardView.CardActions?

    private static let spacing: CGFloat = 7

    var body: some View {
        // Sin `LazyVGrid`: en una fila de `List`, la altura tiene que saberse de una vez.
        VStack(spacing: Self.spacing) {
            ForEach(rows, id: \.first) { row in
                HStack(spacing: Self.spacing) {
                    ForEach(row, id: \.self) { series in
                        if card.cells.indices.contains(series) {
                            SeriesBoxView(card: card, series: series, actions: actions)
                        } else {
                            Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                        }
                    }
                }
            }
        }
    }

    /// Las posiciones de cada fila; la última se completa con huecos, para que midan lo mismo.
    private var rows: [[Int]] {
        let widest = typeSize.isAccessibilitySize ? 3 : 6
        let columns = min(widest, card.cells.count)
        guard columns > 0 else { return [] }
        return stride(from: 0, to: card.cells.count, by: columns).map { Array($0..<($0 + columns)) }
    }
}

/// La casilla de una serie: las reps, del color del día si llegan al objetivo y del de quedarse corta si
/// no, y debajo las de la vez anterior. Se toca para elegirla y otra vez para teclear; mantenerla pulsada
/// abre su menú, que duplica o quita la serie.
struct SeriesBoxView: View {
    @Environment(\.look) private var look
    let card: ExerciseCard
    let series: Int
    let actions: ExerciseCardView.CardActions?
    @FocusState private var isTyping: Bool

    private var cell: ExerciseCard.SeriesCell { card.cells[series] }

    var body: some View {
        if let actions {
            menu(actions)
                .overlay(alignment: .top) {
                    NumberField(value: cell.value.map(String.init) ?? "", placeholder: LogText.emptyRep, isDecimal: false, label: CardAccessibilityText.seriesLabel(series),
                                identifier: AccessibilityID.seriesInput(series), isFocused: $isTyping,
                                type: { actions.type(.reps(series: series), $0) }, commit: actions.commit)
                        .modifier(RepsStyle(color: color))
                        .padding(.top, Self.padding)
                }
        } else {
            box(number: Text(cell.text))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(CardAccessibilityText.seriesLabel(series))
                .accessibilityValue(spoken)
                .accessibilityIdentifier(AccessibilityID.series(series))
        }
    }

    /// Un `Menu` con acción al tocar, y no un `contextMenu`: ese, en una fila de `List`, levanta la fila
    /// entera.
    private func menu(_ actions: ExerciseCardView.CardActions) -> some View {
        Menu {
            Button(TodayText.duplicateSeries(series), systemImage: "plus.square.on.square") { actions.duplicateSeries(series) }
            Button(TodayText.removeSeries(series), systemImage: "trash", role: .destructive) { actions.removeSeries(series) }
                .disabled(!card.canRemoveSeries)
        } label: {
            // El número lo pinta el campo de encima; aquí, su sitio.
            box(number: Text(cell.text).hidden())
                .contentShape(.rect(cornerRadius: CGFloat(look.boxRadius)))
        } primaryAction: {
            tap()
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .keepsOwnHold()
        .adjustableNumber(label: CardAccessibilityText.seriesLabel(series), value: spoken, isSelected: cell.isFocused,
                          isTyping: isTyping, identifier: AccessibilityID.series(series),
                          adjust: { actions.adjust(.reps(series: series), $0) }, activate: tap)
        .accessibilityActions {
            Button(TodayText.duplicateSeries(series)) { actions.duplicateSeries(series) }
            if card.canRemoveSeries {
                Button(TodayText.removeSeries(series)) { actions.removeSeries(series) }
            }
        }
    }

    private func tap() {
        if cell.isFocused { isTyping = true } else { actions?.focusSeries(series) }
    }

    /// Debajo del número cabe otra línea: el peso de cada serie, si un día cambia de una a otra (#117).
    private func box(number: some View) -> some View {
        VStack(spacing: 2) {
            number.modifier(RepsStyle(color: color))
            Text(cell.previous)
                .scaledFont(12)
                .foregroundStyle(Color(look.secondaryText))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, Self.padding)
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity)
        .background { SelectableBox(isSelected: cell.isFocused, hasError: cell.hasError, fill: look.surface2) }
    }

    private static let padding: CGFloat = 9

    private var color: RGB {
        switch cell.state {
        case .done: look.reps(card.day, meetsTarget: true)
        case .filled: look.reps(card.day, meetsTarget: false)
        case .empty: look.reps(card.day, meetsTarget: nil)
        }
    }

    private var spoken: String {
        CardAccessibilityText.seriesValue(cell.value, target: card.targetReps, previous: cell.previous, hasError: cell.hasError)
    }
}

/// Las reps, igual en la casilla y en su campo, para que ocupen lo mismo.
private struct RepsStyle: ViewModifier {
    let color: RGB

    func body(content: Content) -> some View {
        content
            .scaledNumber(26)
            .foregroundStyle(Color(color))
            .lineLimit(1)
            .frame(maxWidth: .infinity)
    }
}
