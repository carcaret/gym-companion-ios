import Presentation
import SwiftUI
import ViewModels

/// El mes en la lista y sus entrenos, con el aspecto de la cabecera de sección que era: se va al
/// desplazar.
struct MonthHeader: View {
    @Environment(\.look) private var look
    let section: HistoryModel.MonthSection

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(section.title)
                .scaledFont(17, .semibold)
                .foregroundStyle(Color(look.text))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(section.workouts)
                .scaledFont(13)
                .foregroundStyle(Color(look.secondaryText))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 18, leading: 20, bottom: 4, trailing: 20))
    }
}

/// Una sesión: el día del mes en un círculo del color de su rutina, la rutina, los dos primeros
/// ejercicios y los récords que tuvo. Sin terminar, el círculo va sin rellenar y lo dice.
struct HistoryRowView: View {
    @Environment(\.look) private var look
    let row: HistoryModel.Row
    /// La línea que la separa de la de arriba.
    let hasDivider: Bool

    var body: some View {
        HStack(spacing: 12) {
            DayCircle(row: row)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.routine).scaledFont(16, .semibold).foregroundStyle(Color(look.text))
                Text(row.summary).scaledFont(14).foregroundStyle(Color(look.secondaryText)).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SessionTag(row: row)
        }
        .padding(.vertical, 9)
        .contentShape(.rect)
        .overlay(alignment: .top) {
            if hasDivider { Rectangle().fill(Color(look.line)).frame(height: 0.5) }
        }
    }
}

/// El día del mes de una sesión, en su círculo; VoiceOver dice también el mes.
struct DayCircle: View {
    @Environment(\.look) private var look
    let row: HistoryModel.Row

    var body: some View {
        let tones = look.trainedDay(row.tint)
        let side = CGFloat(look.thumbnailSide)
        Text(row.day)
            .scaledNumber(19)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(row.isIncomplete ? Color(tones.background) : Color(tones.text))
            .frame(width: side, height: side)
            .background {
                if row.isIncomplete {
                    Circle().strokeBorder(Color(tones.background), lineWidth: 2)
                } else {
                    Circle().fill(Color(tones.background))
                }
            }
            .accessibilityLabel(row.dateLabel)
    }
}

/// Lo que hay que saber de una sesión de un vistazo: que está sin terminar o los récords que tuvo.
struct SessionTag: View {
    @Environment(\.look) private var look
    let row: HistoryModel.Row

    var body: some View {
        if row.isIncomplete {
            TagLabel(text: HistoryText.incomplete, systemImage: "pause.fill").sessionTag(Color(look.accent))
        } else if let records = row.records {
            Text(records).sessionTag(Color(look.trainedDay(row.tint).background))
        }
    }
}

private extension View {
    func sessionTag(_ color: Color) -> some View {
        scaledFont(13, .semibold).foregroundStyle(color).lineLimit(1).fixedSize()
    }
}
