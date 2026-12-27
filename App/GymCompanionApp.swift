import Application
import Domain
import SwiftUI
import ViewModels

@main
struct GymCompanionApp: App {
    private let root = CompositionRoot()
    @Environment(\.scenePhase) private var scenePhase

    private var lifecycle: AppLifecycle { AppLifecycle(app: root.model, sync: root.sync, today: root.today, health: root.health) }

    /// Lo que empieza o termina el reloj, también el descanso, se escucha desde que arranca la app, no
    /// desde la pantalla: el reloj puede despertarla en segundo plano, sin escena.
    init() {
        let lifecycle = lifecycle
        let finished = root.finishedOnWatch()
        Task {
            for await day in finished {
                await lifecycle.workoutFinishedOnWatch(on: day)
            }
        }
        let started = root.startedOnWatch()
        Task {
            for await request in started {
                await lifecycle.workoutStartedOnWatch(request)
            }
        }
        let rest = root.rest
        let restChanges = root.restOnWatch()
        Task {
            for await change in restChanges {
                rest.receive(change)
            }
        }
    }

    @ViewBuilder private var content: some View {
        if root.demo.showsComponents {
            ComponentsGallery()
        } else {
            RootView(root: root)
        }
    }

    var body: some Scene {
        WindowGroup {
            content
                .dismissesKeyboardOnTapOutside()
                .task {
                    await lifecycle.launch()
                    await root.demo.screen?.open(in: root)
                }
                .task { await root.sync.observe() }
                .task {
                    for await _ in root.reconnections() {
                        await lifecycle.reconnected()
                    }
                }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: Task { await lifecycle.becameActive() }
            case .background: Task { await lifecycle.wentToBackground() }
            default: break
            }
        }
    }
}
