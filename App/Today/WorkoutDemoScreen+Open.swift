import Domain

extension WorkoutDemoScreen: DemoScreen {
    func open(in root: CompositionRoot) async {
        root.navigation.show(.routines)
        root.today.select("DIA1")
        await root.today.start()
        switch self {
        case .workout: break
        case .open: root.today.toggleCard("press_banca")
        case .sixSeries:
            await renamePulldown("Jalón al pecho en polea alta con agarre neutro estrecho", in: root)
            await openPulldown(extraSeries: 2, in: root)
        case .skipped:
            await root.today.toggleSkip(at: 1)
            root.today.toggleCard("curl_biceps")
        case .resting:
            await openPulldown(in: root)
            root.rest.start(elapsed: .seconds(30))
        case .overdue:
            await openPulldown(extraSeries: 1, in: root)
            root.rest.start(elapsed: .seconds(95))
        }
    }

    /// El Jalón, que en la demo tiene cuatro series, con alguna más.
    @MainActor private func openPulldown(extraSeries: Int = 0, in root: CompositionRoot) async {
        root.today.toggleCard("jalon_al_pecho")
        for _ in 0..<extraSeries { await root.today.duplicateSeries(3, at: 2) }
    }

    @MainActor private func renamePulldown(_ name: String, in root: CompositionRoot) async {
        guard var data = root.model.data else { return }
        try? data.catalog.update("jalon_al_pecho", name: name, group: .espalda, secondaryGroups: [.biceps])
        await root.model.update(data)
    }
}
