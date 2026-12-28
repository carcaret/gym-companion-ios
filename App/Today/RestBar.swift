import Domain
import Presentation
import SwiftUI
import ViewModels

/// El descanso entre series, acoplado abajo: toda la barra es un botón, que lo empieza y lo para, y se va
/// llenando hasta cumplirse. No cuenta series ni marca nada como hecho. Con las reglas del reloj
/// (`RestModel`).
struct RestBar: View {
    @Environment(\.look) private var look
    let rest: RestModel
    let day: RoutineTint?

    var body: some View {
        // A saltos de un segundo, sin animar el relleno: una animación que no para tiene la pantalla
        // siempre ocupada.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            button(rest.state)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func button(_ state: RestTimer.State) -> some View {
        let isOverdue = if case .overdue = state { true } else { false }
        let tones = look.restBar(day, isOverdue: isOverdue)
        return Button { rest.tap() } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    title(state)
                    Text(WorkoutText.restDetail(state)).scaledFont(13)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(WorkoutText.restAction(state))
                    .scaledFont(16, .bold)
                    .foregroundStyle(Color(tones.action.text))
                    .padding(.horizontal, 17)
                    .padding(.vertical, 11)
                    .background(Color(tones.action.background), in: .capsule)
            }
            .foregroundStyle(Color(tones.text))
            .padding(.leading, 20)
            .padding(.trailing, 12)
            .padding(.vertical, 8)
            .frame(minHeight: 64)
            .background { backdrop(tones) }
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color(look.line)) }
            .contentShape(shape)
        }
        .buttonStyle(DimmedButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state == .idle ? WorkoutText.rest : WorkoutText.stopRest)
        .accessibilityValue(spoken(state))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { rest.tap() }
        .accessibilityIdentifier(AccessibilityID.workoutRest)
    }

    @ViewBuilder private func title(_ state: RestTimer.State) -> some View {
        let text = Text(WorkoutText.restTitle(state))
        if state == .idle {
            text.scaledFont(19, .bold)
        } else {
            text.scaledNumber(29)
        }
    }

    private func spoken(_ state: RestTimer.State) -> String {
        state == .idle ? WorkoutText.restDetail(state) : "\(WorkoutText.restTitle(state)), \(WorkoutText.restDetail(state))"
    }

    private func backdrop(_ tones: RestBarTones) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color(tones.background)
                Color(tones.fill).frame(width: proxy.size.width * rest.progress)
            }
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: CGFloat(look.barRadius)) }
}
