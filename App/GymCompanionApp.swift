import Application
import Domain
import SwiftUI
import ViewModels

@main
struct GymCompanionApp: App {
    private let root = CompositionRoot()
    @Environment(\.scenePhase) private var scenePhase

    private var lifecycle: AppLifecycle { AppLifecycle(app: root.model, sync: root.sync, today: root.today, health: root.health, activity: root.activity) }

    /// Lo que empieza o termina el reloj, también el descanso, en qué ejercicio está y el botón de la pantalla de bloqueo se
    /// escuchan desde que arranca la app, no desde la pantalla: pueden despertarla en segundo plano, sin
    /// escena.
    init() {
        if let watch = root.watch {
            let (lifecycle, rest) = (lifecycle, root.rest)
            Self.listen(watch.finishedOnWatch) { await lifecycle.workoutFinishedOnWatch(on: $0) }
            Self.listen(watch.startedOnWatch) { await lifecycle.workoutStartedOnWatch($0) }
            Self.listen(watch.exerciseOnWatch) { await lifecycle.exerciseChangedOnWatch($0) }
            Self.listen(watch.repsOnWatch) { await lifecycle.repsChangedOnWatch($0) }
            Self.listen(watch.restOnWatch) { rest.receive($0) }
        }
        if let activity = root.activity {
            activity.observe()
            RestIntent.setResting = { await activity.setResting($0) }
        }
    }

    /// Cada lista de avisos, por su lado: terminar un entreno espera a que se suba y no frena el descanso.
    private static func listen<Event: Sendable>(_ events: AsyncStream<Event>, _ handle: @escaping @MainActor (Event) async -> Void) {
        Task { for await event in events { await handle(event) } }
    }

    @ViewBuilder private var content: some View {
        if root.demo.showsComponents {
            ComponentsGallery()
        } else if root.demo.showsLiveActivity {
            LiveActivityGallery()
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
