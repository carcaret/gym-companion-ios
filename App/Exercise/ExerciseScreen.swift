import Domain
import Presentation
import SwiftUI
import ViewModels

/// La ficha de un ejercicio (`AppRoute.exercise`): dónde trabaja, la sesión que se mira con las barras de
/// las últimas o la gráfica de toda su historia en una medida, y sus últimas sesiones, que se abren encima
/// (`AppRoute.session`). Solo pinta `ExerciseModel`.
struct ExerciseScreen: View {
    @Environment(\.look) private var look
    @State private var model: ExerciseModel

    private static let stripHeight: CGFloat = 110

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: ExerciseModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                DayHeader(model.name, subtitle: model.groupName, day: model.day, size: .medium, trailing: { figure })
                if model.isEmpty {
                    ContentUnavailableView(ExerciseText.emptyTitle, systemImage: "chart.xyaxis.line",
                                           description: Text(ExerciseText.emptyMessage))
                } else {
                    tabPicker
                    tabContent.padding(.horizontal, 16)
                    VStack(alignment: .leading, spacing: 14) {
                        if let lookBack = model.lookBack {
                            section(ExerciseText.lookBackTitle, [lookBack])
                        }
                        section(ExerciseText.recentSessions, model.sessions)
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 16)
        }
        .dayHeaderNavigation(model.name)
    }

    /// Dónde trabaja, por el lado del cuerpo que lo enseña.
    private var figure: some View {
        BodyFigure(side: BodyMap.side(for: model.group), levels: model.group.map { [$0: 1] } ?? [:], day: model.day, label: model.groupName)
            .frame(height: 110)
    }

    // MARK: - Las barras y la gráfica

    @ViewBuilder private var tabContent: some View {
        if let shown = model.shown {
            SessionCard(session: shown, day: model.day) {
                if let strip = model.strip {
                    StripChart(bars: strip.bars, day: model.day, height: Self.stripHeight, selected: strip.selectedBar) { model.selectBar($0) }
                } else if let chart = model.chart, let label = model.chartLabel {
                    ProgressChart(chart: chart, day: model.day, label: label, selected: shown) { model.selectPoint(near: $0) }
                }
            }
        }
    }

    private var tabPicker: some View {
        PillRow(inset: 16) {
            ForEach(model.tabs, id: \.self) { tab in
                ChoicePill(title: ExerciseText.tab(tab), isSelected: tab == model.tab, day: model.day) { model.choose(tab) }
                    .accessibilityLabel(ExerciseText.spokenTab(tab))
                    .accessibilityIdentifier(identifier(tab))
            }
        }
    }

    private func identifier(_ tab: ExerciseTab) -> String {
        switch tab {
        case .recent: AccessibilityID.exerciseRecent
        case .measure(let measure): AccessibilityID.exerciseMeasure(measure.rawValue)
        }
    }

    // MARK: - Las sesiones

    private func section(_ title: String, _ sessions: [ExerciseModel.SessionRow]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(title: title).padding(.bottom, 4)
            ForEach(sessions) { session in
                if session.id != sessions.first?.id { RowLine() }
                NavigationLink(value: AppRoute.session(session.date)) { ExerciseSessionRow(session: session, day: model.day) }
                    .buttonStyle(DimmedButtonStyle())
                    .accessibilityLabel(session.spoken)
                    .accessibilityHint(ExerciseText.openSessionHint)
                    .accessibilityIdentifier(AccessibilityID.exerciseSession(session.date.iso))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }
}
