import Presentation
import SwiftUI
import ViewModels

/// Lo que hay que saber de una sesión de la lista de un vistazo: que está sin terminar o los récords que tuvo.
struct SessionTag: View {
    @Environment(\.look) private var look
    let row: HistoryModel.Row

    var body: some View {
        if row.isIncomplete {
            IncompleteTag()
        } else if let records = row.records {
            Text(records).sessionTag(Color(look.trainedDay(row.tint).background))
        }
    }
}

/// Una sesión sin terminar.
struct IncompleteTag: View {
    @Environment(\.look) private var look

    var body: some View {
        TagLabel(text: HistoryText.incomplete, systemImage: "pause.fill").sessionTag(Color(look.accent))
    }
}

private extension View {
    func sessionTag(_ color: Color) -> some View {
        scaledFont(13, .semibold).foregroundStyle(color).lineLimit(1).fixedSize()
    }
}
