import ViewModels

extension ProgressDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .progress: root.navigation.show(.progress)
        case .group: root.navigation.open(.group(.femoralGluteo))
        case .allExercises: root.navigation.open(.allExercises)
        case .catalog: root.navigation.open(.catalog)
        }
    }
}
