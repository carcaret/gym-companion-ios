import Domain
import ViewModels

extension ExerciseDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .exercise: root.navigation.open(.exercise("press_banca", from: "DIA1"))
        case .former: root.navigation.open(.exercise("press_militar", from: nil))
        case .short: root.navigation.open(.exercise("jalon_al_pecho", from: "DIA1"))
        case .single: root.navigation.open(.exercise("dominadas", from: "DIA2"))
        case .long:
            await root.addTwoYearsOfSquats()
            root.navigation.open(.exercise("sentadilla", from: "DIA2"))
        case .never:
            guard var data = root.model.data else { return }
            data.history = []
            await root.model.update(data)
            root.navigation.open(.exercise("sentadilla", from: "DIA2"))
        }
    }
}

private extension CompositionRoot {
    /// Dos años de Sentadilla antes de la primera sesión de la demo, una por semana: sube 2,5 kg cada cinco.
    func addTwoYearsOfSquats() async {
        guard var data = model.data, let first = data.history.map(\.date).min() else { return }
        data.history += (1...104).map { week in
            let step = 104 - week
            let log = ExerciseLog(exerciseID: "sentadilla", series: 3, targetReps: 8,
                                  actualReps: step % 5 < 2 ? [8, 7, 6] : [8, 8, 7], weight: 20 + 2.5 * Double(step / 5))
            return Session(date: first.adding(days: -7 * week), routineID: "DIA2", completed: true, logs: [log])
        }
        await model.update(data)
    }
}
