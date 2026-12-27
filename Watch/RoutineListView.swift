import Presentation
import SwiftUI
import ViewModels

/// Sin entreno en curso: las rutinas, para empezarlo en el reloj. La que toca, primera y grande, con
/// el fondo de su color; las otras, debajo, con el nombre de su color y «Hace N días». Tocar una abre
/// su pantalla de «Empezar», que se cierra con la flecha.
struct RoutineListView: View {
    @Environment(\.look) private var look
    let model: WatchModel
    let routines: [WatchModel.RoutineRow]

    var body: some View {
        NavigationStack {
            List(routines) { routine in
                let tones = RowTones(look: look, day: routine.tint, isHighlighted: routine.isDue)
                Button {
                    model.choose(routine.id)
                } label: {
                    row(routine, tones)
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: CGFloat(look.cardRadius), style: .continuous).fill(Color(tones.background))
                )
                .accessibilityIdentifier(AccessibilityID.watchRoutine(routine.id.rawValue))
            }
            .navigationTitle(WatchText.routines)
            .navigationDestination(isPresented: Binding(presentedWhile: { model.chosenRoutine != nil }, onDismiss: { model.closeChosen() })) {
                ChosenRoutineView(model: model)
            }
        }
    }

    private func row(_ routine: WatchModel.RoutineRow, _ tones: RowTones) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(routine.name)
                .font(routine.isDue ? .title3.weight(.bold) : .headline)
                .foregroundStyle(Color(routine.isDue ? tones.name : look.color(routine.tint)))
                .lineLimit(2)
            if let detail = routine.detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Color(tones.detail))
            }
        }
        .frame(maxWidth: .infinity, minHeight: routine.isDue ? 72 : 44, alignment: .leading)
    }
}
