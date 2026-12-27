import Domain
import Presentation
import SwiftUI
import ViewModels

/// La ficha de un ejercicio (`AppRoute.exercise`). Provisional (#133): la cabecera y las gráficas de
/// toda su historia; el resto es de #138. Solo pinta `ExerciseModel`.
struct ExerciseScreen: View {
    @Environment(\.look) private var look
    @State private var model: ExerciseModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: ExerciseModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                DayHeader(model.name, subtitle: model.groupName, day: model.day, size: .medium, trailing: { figure })
                VStack(spacing: 12) {
                    ForEach(model.charts, id: \.label) { chart in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(chart.axisTitle)
                                .scaledFont(16, .semibold)
                                .foregroundStyle(Color(look.text))
                                .accessibilityAddTraits(.isHeader)
                            ProgressChart(chart: chart)
                        }
                        .card()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .dayHeaderNavigation(model.name)
    }

    /// Dónde trabaja, por el lado del cuerpo que lo enseña.
    private var figure: some View {
        BodyFigure(side: BodyMap.side(for: model.group), levels: model.group.map { [$0: 1] } ?? [:], day: model.day, label: model.groupName)
            .frame(height: 110)
    }
}
