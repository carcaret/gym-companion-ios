import ViewModels

extension MonthDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        switch self {
        case .month: root.navigation.open(.month(root.monthSummary.month))
        }
    }
}
