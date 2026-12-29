import Presentation
import SwiftUI
import ViewModels

/// La página de la izquierda mientras se mide: el pulso en la fila de la hora, como en la del entreno;
/// las kcal en dos fichas y «Terminar», que pregunta antes. Con el color del día y no en rojo: el rojo es
/// para lo que borra. Con letra grande, si no cabe, se desplaza.
struct ControlsPage: View {
    @Environment(\.look) private var look
    let model: WatchModel

    /// Lo que ocupan los puntos de las páginas.
    private static let pageDotsHeight: CGFloat = 12

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                HeartRateLabel(heartRate: model.metrics.heartRate)
                    .inClockRow(height: proxy.safeAreaInsets.top)
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView { content }
                }
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.bottom, Self.pageDotsHeight)
            }
            .ignoresSafeArea(edges: [.top, .bottom])
        }
        .tint(Color(look.color(model.workoutTint)))
        .alert(WatchText.finishTitle, isPresented: Binding(presentedWhile: { model.isFinishPromptPresented }, onDismiss: { model.cancelFinish() })) {
            Button(WatchText.finish) { Task { await model.confirmFinish() } }
                .keyboardShortcut(.defaultAction)
            Button(WatchText.keepTraining, role: .cancel) { model.cancelFinish() }
        } message: {
            Text(model.time.elapsed)
        }
    }

    private var content: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                EnergyTile(value: model.metrics.activeEnergy, label: WatchText.activeEnergy)
                EnergyTile(value: model.metrics.totalEnergy, label: WatchText.totalEnergy)
            }
            Button {
                model.requestFinish()
            } label: {
                Text(WatchText.finish)
                    .frame(maxWidth: .infinity)
            }
            .dayProminent(model.workoutTint)
            .accessibilityIdentifier(AccessibilityID.watchFinish)
            .centeredInRow()
        }
    }
}

/// Una cifra en su ficha, como las del iPhone (`FigureTiles`).
private struct EnergyTile: View {
    @Environment(\.look) private var look
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .scaledNumber(27)
                .foregroundStyle(Color(look.text))
            Text(label)
                .font(.footnote)
                .foregroundStyle(Color(look.secondaryText))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(look.surface), in: .rect(cornerRadius: CGFloat(look.cardRadius), style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
