import Domain
import Presentation
import SwiftUI
import ViewModels

/// La ficha de un ejercicio (`AppRoute.exercise`): dónde trabaja, las barras de las últimas sesiones
/// o la gráfica de toda su historia en una medida, su mejor marca y sus últimas sesiones, que se abren
/// encima (`AppRoute.session`). Solo pinta `ExerciseModel`.
struct ExerciseScreen: View {
    @Environment(\.look) private var look
    @State private var model: ExerciseModel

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
                        FigureTiles(figures: model.figures)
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
        if let recent = model.recent {
            RecentCard(recent: recent, day: model.day) { touch in
                switch touch {
                case .tap(let bar), .drag(let bar): model.selectBar(bar)
                case .end: break
                }
            }
        } else if let chart = model.chart, let label = model.chartLabel {
            ProgressChart(chart: chart, day: model.day, label: label, selected: model.selectedPoint) { touched($0) }
                .expiringBubble($model.selection)
                // Al cambiar de medida, el punto elegido sigue y el bocadillo dura otra vez lo suyo.
                .id(chart.measure)
                .card()
        }
    }

    private func touched(_ touch: ChartTouch<LocalDate>) {
        switch touch {
        case .tap(let day): model.tap(near: day)
        case .drag(let day): model.drag(near: day)
        case .end: model.selection.endDrag()
        }
    }

    private var tabPicker: some View {
        // Con letra grande no caben a lo ancho.
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(model.tabs, id: \.self) { tab in
                    Button { model.choose(tab) } label: { Text(ExerciseText.tab(tab)) }
                        .buttonStyle(.dayPill(.small(isProminent: tab == model.tab), model.day))
                        .accessibilityLabel(ExerciseText.spokenTab(tab))
                        .accessibilityAddTraits(tab == model.tab ? .isSelected : [])
                        .accessibilityIdentifier(identifier(tab))
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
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
            Text(title)
                .scaledFont(20, .bold)
                .foregroundStyle(Color(look.text))
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            ForEach(sessions) { session in
                if session.id != sessions.first?.id { Rectangle().fill(Color(look.line)).frame(height: 1) }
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
