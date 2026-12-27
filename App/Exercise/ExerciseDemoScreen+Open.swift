import Domain
import ViewModels

extension ExerciseDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .exercise: root.navigation.open(.exercise("press_banca", from: "DIA1"))
        case .former: root.navigation.open(.exercise("press_militar", from: nil))
        }
    }
}
