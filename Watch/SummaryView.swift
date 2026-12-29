import Presentation
import SwiftUI
import ViewModels

/// El entreno terminado y guardado en Salud: la pantalla del descanso con el borde completo. El día en la
/// fila de la hora, el tiempo en grande, lo medido y los récords, si los hay. Tocar en cualquier sitio lo
/// cierra, como el descanso.
struct SummaryView: View {
    @Environment(\.look) private var look
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let summary: WatchModel.Summary
    let done: () -> Void

    var body: some View {
        GeometryReader { proxy in
            Button(action: done) {
                VStack(spacing: 0) {
                    routine
                        .inClockRow(height: proxy.safeAreaInsets.top)
                    figures
                        .frame(maxHeight: .infinity)
                }
                .opacity(isLuminanceReduced ? WatchOpacity.wristDown : 1)
            }
            .buttonStyle(.wholeArea)
            .centeredInRow()
            .accessibilityHint(WatchText.closeSummaryHint)
            .accessibilityIdentifier(AccessibilityID.watchDone)
            .overlay {
                RestRing(progress: 1, day: summary.tint, isDimmed: isLuminanceReduced, clockCenter: proxy.safeAreaInsets.top / 2)
            }
            .ignoresSafeArea()
        }
    }

    private var routine: some View {
        Text(summary.routine ?? "")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(look.color(summary.tint)))
            .lineLimit(1)
            // Sin llegar a la hora, con un nombre largo.
            .frame(maxWidth: 90, alignment: .leading)
    }

    private var figures: some View {
        VStack(spacing: 2) {
            Text(WatchText.finished)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(look.secondaryText))
            Text(summary.duration)
                .scaledNumber(58)
                .foregroundStyle(Color(look.color(summary.tint)))
            Text(summary.measured)
                .scaledNumber(15, .semibold)
                .foregroundStyle(Color(look.text))
            if let records = summary.records {
                Label(records, systemImage: "trophy.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(look.warning))
                    .padding(.top, 4)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        // Lejos del borde.
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }
}
