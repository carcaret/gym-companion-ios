import Presentation
import SwiftUI
import ViewModels

/// PRUEBA DE DISEÑO (`-tira historia`): sin gráfica. Las últimas sesiones van en filas encima de las
/// series de hoy, alineadas con ellas: cada columna es la historia de esa serie, de arriba (la más
/// antigua) abajo (hoy, con sus celdas de siempre).
struct SeriesHistoryView: View {
    let card: ExerciseCard
    let onTap: ((Int) -> Void)?

    private static let rows = 3
    private static let labelWidth: CGFloat = 58

    private var previous: [(date: String, session: StripSession)] {
        let sessions = (card.strip?.bars ?? []).compactMap { bar in bar.session.flatMap { $0.isCurrent ? nil : (bar.dateLabel, $0) } }
        return Array(sessions.suffix(Self.rows)).map { (date: $0.0, session: $0.1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(TodayText.seriesSectionLabel).sectionLabelStyle()
                Spacer()
                if let status = card.strip?.status {
                    Text(status.text)
                        .scaledFont(11, .medium)
                        .foregroundStyle(status == .met ? Theme.greenSoft : Theme.below)
                }
            }
            row(label: Text(""), sublabel: nil) {
                ForEach(card.cells.indices, id: \.self) { series in
                    Text(card.cells[series].label).scaledFont(11).foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(Array(previous.enumerated()), id: \.offset) { index, item in
                let changes = index > 0 && item.session.weightLabel != nil
                if changes {
                    Rectangle().fill(Theme.borderStrong).frame(height: 0.5).padding(.leading, Self.labelWidth)
                }
                row(label: Text(item.date), sublabel: item.session.weightText) {
                    ForEach(card.cells.indices, id: \.self) { series in
                        let rep = series < item.session.reps.count ? item.session.reps[series] : nil
                        Text(rep.map(String.init) ?? "")
                            .scaledFont(14, .medium)
                            .monospacedDigit()
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 24)
                    }
                }
            }
            if card.strip?.bars.last?.session?.startsNewWeight == true {
                Rectangle().fill(Theme.borderStrong).frame(height: 0.5).padding(.leading, Self.labelWidth)
            }
            row(label: Text("Hoy"), sublabel: LogText.weight(card.weight)) {
                ForEach(Array(card.cells.enumerated()), id: \.offset) { series, cell in
                    SeriesCellView(cell: cell, index: series, targetReps: card.targetReps,
                                   onTap: onTap.map { tap in { tap(series) } }, showsLabel: false)
                }
            }
        }
    }

    private func row<Cells: View>(label: Text, sublabel: String?, @ViewBuilder cells: () -> Cells) -> some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                label.scaledFont(12, .medium).foregroundStyle(Theme.text)
                if let sublabel { Text(sublabel).scaledFont(10).foregroundStyle(Theme.textSecondary) }
            }
            .frame(width: Self.labelWidth, alignment: .leading)
            cells()
        }
    }
}
