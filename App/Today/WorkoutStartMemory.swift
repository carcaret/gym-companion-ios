import SwiftUI
import ViewModels

extension View {
    /// Recuerda cuándo empezó el entreno, para que el tiempo siga bien si iOS cierra la app a medias: el
    /// `db.json` no guarda la hora, y el modelo la cuenta desde que arranca la app.
    func remembersWorkoutStart(_ model: TodayModel) -> some View {
        modifier(WorkoutStartMemory(model: model))
    }
}

private struct WorkoutStartMemory: ViewModifier {
    let model: TodayModel
    /// En segundos desde 1970; 0, sin entreno.
    @AppStorage("inicio-del-entreno") private var savedStart = 0.0

    func body(content: Content) -> some View {
        content
            .onAppear {
                let now = Date.now.timeIntervalSince1970
                if let elapsed = model.elapsed {
                    savedStart = now - elapsed / .seconds(1)
                } else if Calendar.current.isDateInToday(Date(timeIntervalSince1970: savedStart)) {
                    model.recoverStart(elapsed: .seconds(now - savedStart))
                }
            }
            .onChange(of: model.hasActiveWorkout) { _, isActive in if !isActive { savedStart = 0 } }
    }
}
