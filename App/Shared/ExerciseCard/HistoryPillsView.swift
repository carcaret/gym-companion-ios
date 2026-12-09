import Presentation
import SwiftUI

/// PRUEBA DE DISEÑO (`-tira pilas`): cada sesión es una pila de pastillas, una por serie, y cada
/// pastilla se llena hasta su objetivo. Cerrar un peso es llenar todas.
struct HistoryPillsView: View {
    let strip: HistoryStripContent

    private static let pillHeight: CGFloat = 7

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(ProgressText.recentSessions).sectionLabelStyle()
                Spacer()
                if let status = strip.status {
                    Text(status.text)
                        .scaledFont(11, .medium)
                        .foregroundStyle(status == .met ? Theme.greenSoft : Theme.below)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(strip.bars.enumerated()), id: \.offset) { _, bar in
                    column(bar)
                        .overlay(alignment: .leading) {
                            if bar.session?.startsNewWeight == true {
                                Rectangle().fill(Theme.borderStrong).frame(width: 1)
                            }
                        }
                }
            }
        }
    }

    private func column(_ bar: StripBar) -> some View {
        VStack(spacing: 5) {
            Text(bar.session?.weightLabel ?? " ")
                .scaledFont(10)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize()
            pills(bar)
                .padding(4)
                .overlay {
                    if bar.isCurrent { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.text.opacity(0.5), lineWidth: 1) }
                }
            Text(bar.dateLabel)
                .scaledFont(11)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 3)
    }

    @ViewBuilder
    private func pills(_ bar: StripBar) -> some View {
        VStack(spacing: 4) {
            switch bar.kind {
            case .empty:
                ForEach(0..<4, id: \.self) { _ in pill(fraction: 0, track: Theme.border.opacity(0.35)) }
            case .skipped:
                ForEach(0..<4, id: \.self) { _ in pill(fraction: 0, track: Theme.red.opacity(0.25)) }
            case .session(let session):
                ForEach(Array(session.reps.enumerated()), id: \.offset) { _, rep in
                    let fraction = session.seriesTarget > 0 ? min(1, Double(rep ?? 0) / Double(session.seriesTarget)) : 0
                    pill(fraction: fraction, track: Theme.border)
                }
            }
        }
    }

    private func pill(fraction: Double, track: Color) -> some View {
        Capsule()
            .fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule().fill(Theme.accent).frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: Self.pillHeight)
    }
}
