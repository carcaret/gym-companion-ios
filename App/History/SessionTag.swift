import Presentation
import SwiftUI
import ViewModels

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
