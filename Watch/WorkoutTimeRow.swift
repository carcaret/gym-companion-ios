import Presentation
import SwiftUI
import ViewModels

/// La fila que se toca para descansar: en grande, el tiempo del entreno y a su lado «toca para
/// descansar»; descansando, el mismo tiempo en pequeño y cómo va el descanso, que se ve en grande debajo
/// (`RestCount`).
struct WorkoutTimeRow: View {
    @Environment(\.look) private var look
    let time: WatchModel.Time
    let day: RoutineTint?
    let isDimmed: Bool

    var body: some View {
        // El tiempo en grande está siempre, aunque descansando no se vea: así la fila no cambia de
        // alto ni lo de debajo de sitio.
        ZStack(alignment: .bottom) {
            HStack(spacing: 6) {
                Text(time.elapsed)
                    .scaledNumber(44)
                    .foregroundStyle(Color(look.color(day)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .layoutPriority(1)
                Text(time.restLabel)
                    .font(.caption2)
                    .foregroundStyle(Color(look.secondaryText))
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .opacity(isResting ? 0 : 1)
            .accessibilityHidden(isResting)
            if isResting {
                VStack(spacing: 2) {
                    workoutTime
                    Text(time.restLabel)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(time.restPhase == .overdue ? look.color(day) : look.secondaryText))
                        .minimumScaleFactor(0.7)
                }
                .lineLimit(1)
                .padding(.horizontal, 22)
            }
        }
        // Ya es lo más grande de la pantalla: creciendo más, no dejaba sitio al ejercicio.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .opacity(isDimmed ? WatchOpacity.wristDown : 1)
    }

    /// Con el cronómetro delante, para no confundirlo con el descanso ni con la hora.
    private var workoutTime: some View {
        HStack(spacing: 3) {
            Image(systemName: "stopwatch")
            Text(time.elapsed)
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(Color(look.text))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WatchText.workoutTime)
        .accessibilityValue(time.elapsed)
        .accessibilityIdentifier(AccessibilityID.watchWorkoutTime)
    }

    private var isResting: Bool { time.restPhase != .idle }
}
