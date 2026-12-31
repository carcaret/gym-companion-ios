import Domain
import Presentation
import SwiftUI
import ViewModels

/// Un grupo muscular (`AppRoute.group`): sus series en cada una de las últimas semanas y lo que pone cada
/// ejercicio, que abre su ficha. Como el resumen del mes, no es de ningún día. Solo pinta `GroupModel`.
struct GroupScreen: View {
    @Environment(\.look) private var look
    @State private var model: GroupModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: GroupModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        let page = model.page
        ScrollView {
            VStack(spacing: 14) {
                DayHeader(model.name, subtitle: page.perWeek, day: nil, size: .medium, trailing: { thumbnail })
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

    /// El grupo, como en la ficha de un ejercicio y con el color de Progreso; los ejercicios sin grupo no
    /// están en el dibujo.
    @ViewBuilder private var thumbnail: some View {
        if BodyMap.draws(model.group) {
            ExerciseThumbnail(group: model.group, day: .day1, side: CGFloat(look.headerThumbnailSide))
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
