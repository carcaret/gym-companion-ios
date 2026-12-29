import SwiftUI
import ViewModels

/// El entreno en curso, empujado sobre Entrenar: se vuelve con la flecha de la barra o deslizando desde
/// el borde, como en cualquier app de iOS. Volver no lo termina: se sigue desde Entrenar.
struct WorkoutPushedScreen: View {
    let model: TodayModel
    let rest: RestModel

    var body: some View {
        ActiveWorkoutView(model: model, rest: rest).navigationTitle(model.title)
    }
}
