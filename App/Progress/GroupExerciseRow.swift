import Presentation
import SwiftUI
import ViewModels

/// Lo que pone un ejercicio en su grupo: sus series por semana y, debajo, su barra frente al que más pone, del
/// color de su día. Abre su ficha.
struct GroupExerciseRow: View {
    @Environment(\.look) private var look
    let exercise: GroupModel.ExerciseRow

    private static let barHeight: CGFloat = 6

    var body: some View {
        NavigationLink(value: exercise.route) {
            HStack(spacing: 12) {
                VStack(spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(exercise.name)
                            .scaledFont(16, .semibold)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(exercise.perWeek).scaledNumber(17, .semibold).fixedSize()
                    }
                    .foregroundStyle(Color(look.text))
                    bar
                }
                Image(systemName: "chevron.right").scaledFont(13, .semibold).foregroundStyle(Color(look.secondaryText))
            }
            .padding(.vertical, 11)
            .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .accessibilityLabel(exercise.spoken)
        .accessibilityIdentifier(AccessibilityID.groupExercise(exercise.exerciseID.rawValue))
    }

    private var bar: some View {
        Capsule()
            .fill(Color(look.groupBar.track))
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(Color(look.exerciseBar(exercise.day, isIndirect: exercise.isIndirect)))
                        .frame(width: max(Self.barHeight, geometry.size.width * CGFloat(exercise.share)))
                }
            }
            .frame(height: Self.barHeight)
    }
}
