import Presentation
import SwiftUI
import ViewModels

/// Un ejercicio de lo que toca hoy: su miniatura, el nombre, el peso y las reps de la sesión de la que
/// sale el plan y cómo va respecto al objetivo.
struct PlannedExerciseRow: View {
    @Environment(\.look) private var look
    let exercise: TodayModel.PlannedExercise
    let day: RoutineTint?

    var body: some View {
        HStack(spacing: 11) {
            ExerciseThumbnail(group: exercise.group, day: day)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .scaledFont(16, .semibold)
                    .foregroundStyle(Color(look.text))
                WeightAndReps(weight: exercise.weight, reps: exercise.reps, day: day)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let tag = exercise.tag {
                Text(tag.text)
                    .scaledNumber(14, .semibold)
                    .foregroundStyle(Color(tag.isBelowTarget ? look.belowTarget : look.color(day)))
                    .fixedSize()
            }
        }
        .padding(.vertical, 9)
        .frame(minHeight: 62)
        .contentShape(.rect)
    }
}
