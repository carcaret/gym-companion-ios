import Domain
import ViewModels

extension MonthDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .month:
            root.navigation.open(.month(root.monthSummary.month))
        case .full:
            // El anterior al último con entrenos: los de la demo lo llenan de principio a fin.
            guard let last = root.model.data?.history.map(\.date).max() else { return }
            root.navigation.open(.month(YearMonth(of: last).adding(months: -1)))
        case .sparse:
            guard let month = await root.addFirstWorkout() else { return }
            root.navigation.open(.month(month))
        }
    }
}

private extension CompositionRoot {
    /// Un entreno suelto en el mes de antes de la primera sesión de la demo, que devuelve.
    func addFirstWorkout() async -> YearMonth? {
        guard var data = model.data, let first = data.history.map(\.date).min() else { return nil }
        let month = YearMonth(of: first).adding(months: -1)
        let log = ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 9, 8], weight: 45)
        data.history.append(Session(date: month.lastDay, routineID: "DIA1", completed: true, logs: [log]))
        await model.update(data)
        return month
    }
}
