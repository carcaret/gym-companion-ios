import Domain

extension RoutinesDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        root.navigation.show(.routines)
        switch self {
        case .routines: break
        case .day1: root.today.select("DIA1")
        case .day2: root.today.select("DIA2")
        case .day3: root.today.select("DIA3")
        case .resume:
            await WorkoutDemoScreen.workout.open(in: root)
            root.today.leaveWorkout()
        }
    }
}
