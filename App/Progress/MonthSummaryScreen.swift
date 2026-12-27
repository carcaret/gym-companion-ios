import Domain
import Presentation
import SwiftUI
import ViewModels

/// El resumen de un mes (`AppRoute.month`): sus entrenos frente a los del anterior, el cuerpo con el
/// trabajo hecho, lo que ha subido de peso, los récords de reps y la racha. Se pasa de mes con las
/// flechas; deslizar es volver. Solo pinta `MonthSummaryModel`.
struct MonthSummaryScreen: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var model: MonthSummaryModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: MonthSummaryModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        let page = model.page
        ScrollView {
            VStack(spacing: 20) {
                DayHeader(page.title, overline: MonthSummaryText.title, subtitle: page.workouts, day: nil, size: .medium,
                          trailing: { trailing(page) })
                VStack(alignment: .leading, spacing: 20) {
                    if page.isEmpty {
                        ContentUnavailableView(MonthSummaryText.emptyTitle, systemImage: "calendar",
                                               description: Text(MonthSummaryText.emptyMessage))
                    }
                    if !page.increases.isEmpty { increases(page) }
                    if !page.figures.isEmpty { figures(page.figures) }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 16)
        }
        .dayHeaderNavigation(MonthSummaryText.title)
    }

    // MARK: - La cabecera

    /// El cuerpo y, debajo, las flechas, que no se mueven al pasar de mes.
    private func trailing(_ page: MonthSummaryModel.Page) -> some View {
        VStack(spacing: 6) {
            figure(page)
            HStack(spacing: 0) {
                StepArrow(symbol: "chevron.left", label: HistoryText.previousMonth, isEnabled: model.canShowPrevious) { model.showPrevious() }
                    .accessibilityIdentifier(AccessibilityID.monthPrevious)
                StepArrow(symbol: "chevron.right", label: HistoryText.nextMonth, isEnabled: model.canShowNext) { model.showNext() }
                    .accessibilityIdentifier(AccessibilityID.monthNext)
            }
        }
    }

    /// De frente y de espaldas, con más color cuanto más trabajo. Para VoiceOver es un solo dibujo, con
    /// una frase; sin nada que pintar, solo está para que la cabecera no cambie de alto.
    private func figure(_ page: MonthSummaryModel.Page) -> some View {
        let description = page.bodyDescription ?? ""
        return HStack(spacing: 8) {
            ForEach(BodySide.allCases, id: \.self) { side in
                BodyFigure(side: side, levels: page.bodyLevels, day: nil, label: description)
            }
        }
        .frame(height: 110)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier(AccessibilityID.monthBody)
        .accessibilityHidden(page.bodyDescription == nil)
    }

    // MARK: - Lo que ha mejorado

    private func increases(_ page: MonthSummaryModel.Page) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(MonthSummaryText.increasesTitle).scaledFont(20, .bold).foregroundStyle(Color(look.text))
                Text(page.increasesCount).scaledFont(14).foregroundStyle(Color(look.secondaryText))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, 4)
            ForEach(page.increases) { row in
                if row.id != page.increases.first?.id { Rectangle().fill(Color(look.line)).frame(height: 1) }
                increaseRow(row)
            }
        }
    }

    private func increaseRow(_ row: MonthSummaryModel.IncreaseRow) -> some View {
        // Con letra grande, los pesos debajo del nombre: al lado lo partían en trozos.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(row.name)
                .scaledFont(16, .semibold)
                .foregroundStyle(Color(look.text))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(row.weights)
                .scaledNumber(16, .semibold)
                .foregroundStyle(Color(look.text))
                .fixedSize()
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spoken)
        .accessibilityIdentifier(AccessibilityID.monthIncrease(row.exerciseID.rawValue))
    }

    private func figures(_ figures: [Figure]) -> some View {
        // Con letra grande, una debajo de otra.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 9))
        return layout {
            ForEach(figures, id: \.self) { FigureTile(figure: $0) }
        }
        // Las dos igual de altas, aunque una etiqueta ocupe más líneas.
        .fixedSize(horizontal: false, vertical: true)
    }
}
