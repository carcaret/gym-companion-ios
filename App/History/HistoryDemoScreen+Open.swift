import ViewModels

extension HistoryDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        root.navigation.show(.history)
        switch self {
        // A mano: si no, saldría lo que se dejó elegido la última vez.
        case .history: root.history.calendar.span = .month
        case .year: root.history.calendar.span = .year
        case .session:
            if let last = root.history.rows.first { root.navigation.open(.session(last.date)) }
        }
    }
}
