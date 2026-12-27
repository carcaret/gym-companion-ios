import ViewModels

/// Una pantalla en la que se puede abrir la demo (`-pantalla`), sin recorrer la app hasta ella. Los
/// nombres de cada una están en `Shared/Screens`, que comparten los tests de interfaz, y cómo se llega,
/// en la carpeta de la pantalla.
protocol DemoScreen: Sendable {
    init?(rawValue: String)

    /// Con los datos ya cargados. Una compartida (`AppRoute`) se empuja en la pestaña visible.
    @MainActor func open(in root: CompositionRoot) async
}

/// La pantalla pedida al arrancar y la pestaña en la que se abre.
struct DemoScreenRequest {
    private static let screens: [any DemoScreen.Type] = [
        RoutinesDemoScreen.self, WorkoutDemoScreen.self, HistoryDemoScreen.self, ProgressDemoScreen.self,
        ExerciseDemoScreen.self, MonthDemoScreen.self,
    ]

    private let screen: any DemoScreen
    private let tab: AppTab?

    /// `nil` si no se pide ninguna. Un nombre que no existe es un fallo del test: se para y lo dice, en
    /// vez de abrir la app como si nada.
    init?(arguments: [String]) {
        guard let name = LaunchArgument.screen.value(in: arguments) else { return nil }
        guard let screen = Self.screens.lazy.compactMap({ $0.init(rawValue: name) }).first else {
            fatalError("No hay ninguna pantalla de demo «\(name)»")
        }
        self.screen = screen
        tab = LaunchArgument.tab.value(in: arguments).map { value in
            guard let tab = AppTab(rawValue: value) else { fatalError("No hay ninguna pestaña «\(value)»") }
            return tab
        }
    }

    @MainActor func open(in root: CompositionRoot) async {
        if let tab { root.navigation.show(tab) }
        await screen.open(in: root)
    }
}
