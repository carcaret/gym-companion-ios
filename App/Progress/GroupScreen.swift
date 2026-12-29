import Domain
import Presentation
import SwiftUI
import ViewModels

/// Un grupo muscular (`AppRoute.group`): sus series en cada una de las últimas semanas y lo que pone cada
/// ejercicio, que abre su ficha. Como el resumen del mes, no es de ningún día. Solo pinta `GroupModel`.
struct GroupScreen: View {
    @State private var model: GroupModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: GroupModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        let page = model.page
        ScrollView {
            VStack(spacing: 14) {
                DayHeader(model.name, subtitle: page.perWeek, day: nil, size: .medium, trailing: { figure })
                VStack(alignment: .leading, spacing: 18) {
                    GroupWeeksChart(weeks: page.weeks).card()
                    ForEach(page.sections, id: \.title) { section($0) }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 16)
        }
        .dayHeaderNavigation(model.name)
    }

    /// El grupo, por el lado del cuerpo que lo enseña y con los colores de Progreso, como en el resumen del
    /// mes; los ejercicios sin grupo no están en el dibujo.
    @ViewBuilder private var figure: some View {
        if let group = model.group, BodyMap.draws(group) {
            BodyFigure(side: BodyMap.side(for: group), levels: [group: 1], day: .day1, label: model.name)
                .environment(\.lookPlace, .content)
                .frame(height: 110)
        }
    }

    private func section(_ section: GroupModel.Section) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(title: section.title, detail: section.perWeek).padding(.bottom, 4)
            ForEach(section.exercises) { exercise in
                if exercise.id != section.exercises.first?.id { RowLine() }
                GroupExerciseRow(exercise: exercise)
            }
        }
    }
}
