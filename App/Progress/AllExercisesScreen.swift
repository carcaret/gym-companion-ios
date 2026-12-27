import Domain
import Presentation
import SwiftUI
import ViewModels

/// Todos los ejercicios con historial (`AppRoute.allExercises`). Provisional (#133): la lista, que abre
/// la ficha de cada uno; el resto es de #137. Solo pinta `AllExercisesModel`.
struct AllExercisesScreen: View {
    @Environment(\.look) private var look
    let model: AllExercisesModel

    var body: some View {
        List(model.rows) { row in
            NavigationLink(value: AppRoute.exercise(row.exerciseID, from: nil)) {
                HStack(spacing: 12) {
                    ExerciseThumbnail(group: row.group, day: row.day)
                    Text(row.name).foregroundStyle(Color(look.text))
                }
            }
            .accessibilityIdentifier(AccessibilityID.allExercisesRow(row.exerciseID.rawValue))
            .listRowBackground(Color(look.surface))
        }
        .navigationTitle(ProgressText.allExercises)
    }
}
