import ViewModels

extension ProgressDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .progress: root.navigation.show(.progress)
        case .allExercises: root.navigation.open(.allExercises)
        case .catalog: root.navigation.open(.catalog)
        }
    }
}
