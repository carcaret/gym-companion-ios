import Presentation
import SwiftUI
import ViewModels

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
