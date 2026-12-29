import Presentation
import SwiftUI
import ViewModels

/// La rutina y «Empezar», con su color: la elegida en la lista del reloj, o la del
/// entreno en curso en el iPhone que el reloj aún no mide (lo normal es que lo haya abierto ya el
/// iPhone al empezar allí).
struct ReadyView: View {
    @Environment(\.look) private var look
    let ready: WatchModel.Ready
    let start: () -> Void

    var body: some View {
        let button = look.primaryButton(ready.tint, in: .content)
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text(ready.routine)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color(look.color(ready.tint)))
                    .lineLimit(2)
                Text(ready.detail)
                    .foregroundStyle(Color(look.secondaryText))
                if let error = ready.error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(Color(look.error))
                }
                Button(action: start) {
                    Label(WatchText.start, systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(button.background))
                .foregroundStyle(Color(button.text))
                .disabled(ready.isStarting)
                .accessibilityIdentifier(AccessibilityID.watchStart)
                .centeredInRow()
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
