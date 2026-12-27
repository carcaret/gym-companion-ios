import Presentation
import SwiftUI
import ViewModels

/// El resumen de un mes (`AppRoute.month`). Provisional (#133): el mes y sus entrenos; el resto es de
/// #139. Solo pinta `MonthSummaryModel`.
struct MonthSummaryScreen: View {
    @State private var model: MonthSummaryModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: MonthSummaryModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            MonthSummaryFigures(model: model)
                .card()
                .padding(16)
        }
        .navigationTitle(MonthSummaryText.title)
    }
}
