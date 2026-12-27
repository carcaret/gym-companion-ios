import ViewModels

extension HistoryDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        root.navigation.show(.history)
        switch self {
        case .history: break
        case .year: root.history.calendarSpan = .year
        case .session:
            if let last = root.history.rows.first { root.history.open(last.date) }
        }
    }
}
