import Presentation
import SwiftUI
import ViewModels

/// Todos los ejercicios del entreno, con su peso y sus reps y el actual marcado. Tocar uno salta a
/// él y cierra la lista. Los saltados, atenuados salvo el «Saltado».
struct ExerciseListView: View {
    @Environment(\.look) private var look
    let model: WatchModel

    var body: some View {
        ScrollViewReader { proxy in
            List(model.exercises) { exercise in
                let tones = tones(of: exercise)
                Button {
                    model.pickExercise(at: exercise.id)
                } label: {
                    row(exercise, tones)
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: CGFloat(look.cardRadius), style: .continuous).fill(Color(tones.background))
                )
                .accessibilityIdentifier(AccessibilityID.watchExerciseRow(exercise.id))
                .accessibilityHint(WatchText.pickExerciseHint)
                .accessibilityAddTraits(isCurrent(exercise) ? .isSelected : [])
            }
            .onAppear { proxy.scrollTo(model.exerciseIndex, anchor: .center) }
        }
    }

    private func row(_ exercise: WatchModel.Exercise, _ tones: RowTones) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(Color(tones.name))
                    .lineLimit(2)
                Text(exercise.summary)
                    .scaledNumber(14, .medium)
                    .foregroundStyle(Color(tones.detail))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel("\(exercise.weight), \(exercise.spokenReps)")
            }
            .opacity(exercise.isSkipped ? WatchOpacity.skipped : 1)
            if let status = exercise.status {
                Text(status)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(tones.detail))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    }

    private func isCurrent(_ exercise: WatchModel.Exercise) -> Bool { exercise.id == model.exerciseIndex }

    private func tones(of exercise: WatchModel.Exercise) -> RowTones {
        RowTones(look: look, day: model.workoutTint, isHighlighted: isCurrent(exercise))
    }
}

/// Los colores de una fila de las listas del reloj: la que manda (el ejercicio actual, la rutina que
/// toca), como el botón principal; las demás, como una tarjeta.
struct RowTones {
    let background: Tone
    let name: RGB
    let detail: Tone

    init(look: Look, day: RoutineTint?, isHighlighted: Bool) {
        if isHighlighted {
            let button = look.primaryButton(day, in: .content)
            background = button.background
            name = button.text
            detail = look.secondaryInk
        } else {
            background = Tone(look.surface)
            name = look.text
            detail = Tone(look.secondaryText)
        }
    }
}
