import Domain

extension WorkoutDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        root.navigation.show(.routines)
        root.today.select("DIA1")
        await root.today.start()
        switch self {
        case .workout: break
        case .resting: root.rest.tap()
        }
    }
}
