import Presentation
import SwiftUI
import ViewModels

/// La pregunta de «Terminar», a pantalla completa: el tiempo que lleva, terminar o seguir. No es una alerta
/// porque watchOS pinta sus botones en gris o en rojo, y el rojo es para lo que borra.
struct FinishPrompt: View {
    @Environment(\.look) private var look
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let model: WatchModel

    var body: some View {
        ScrollsIfNeeded {
            VStack(spacing: 6) {
                question
                    .padding(.bottom, 4)
                button(WatchText.finish, look.primaryButton(model.workoutTint, in: .content), id: AccessibilityID.watchConfirmFinish) {
                    Task { await model.confirmFinish() }
                }
                button(WatchText.keepTraining, look.secondaryButton(nil, in: .content), id: AccessibilityID.watchKeepTraining) {
                    model.cancelFinish()
                }
            }
        }
        .opacity(isLuminanceReduced ? WatchOpacity.wristDown : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Tapa las páginas, que siguen debajo, y no deja pasar los toques.
        .background { Color(look.background).ignoresSafeArea() }
        .contentShape(.rect)
        .accessibilityAddTraits(.isModal)
    }

    private var question: some View {
        VStack(spacing: 0) {
            Text(WatchText.finishTitle)
                .font(.headline)
                .foregroundStyle(Color(look.text))
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Text(model.time.elapsed)
                    .scaledNumber(30)
                    .foregroundStyle(Color(look.color(model.workoutTint)))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func button(_ title: String, _ tones: ButtonTones, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .pillButton(tones)
        .accessibilityIdentifier(id)
        .centeredInRow()
    }
}
