import Domain
import Observation

/// Las pestañas de la app, en el orden de la barra.
public enum AppTab: String, Hashable, Sendable, CaseIterable {
    case routines, history, progress

    /// La guardada con `rawValue`. Gráficas ya no es una pestaña (2026-12-27): lo suyo está en Progreso.
    init?(saved: String) {
        self.init(rawValue: saved == "charts" ? Self.progress.rawValue : saved)
    }
}

/// La pestaña visible (`navigateToTab` de la PWA) y lo que hay empujado en cada una (`AppRoute`), que se
/// conserva al cambiar de pestaña, como en iOS.
@MainActor
@Observable
public final class NavigationModel {
    /// Tocar otra vez la pestaña activa: su pantalla vuelve a la de entrada. `count` distingue un
    /// toque del siguiente.
    public struct Reselection: Equatable, Sendable {
        public let tab: AppTab
        public let count: Int
    }

    public private(set) var selectedTab: AppTab = .routines
    public private(set) var reselection: Reselection?
    private var paths: [AppTab: [AppRoute]] = [:]

    public init() {}

    /// La pestaña de la última vez (`SceneStorage`), al abrir la app: no es un toque. Un nombre que
    /// no es de ninguna pestaña no cambia nada.
    public func restore(_ rawValue: String?) {
        guard let tab = rawValue.flatMap(AppTab.init(saved:)) else { return }
        selectedTab = tab
    }

    /// Tocar una pestaña. Tocar otra vez la activa vacía su pila.
    public func select(_ tab: AppTab) {
        if tab == selectedTab {
            paths[tab] = nil
            reselection = Reselection(tab: tab, count: (reselection?.count ?? 0) + 1)
        } else {
            selectedTab = tab
        }
    }

    /// Ir a la entrada de una pestaña desde otra pantalla (abrir una sesión en el Historial).
    public func show(_ tab: AppTab) {
        paths[tab] = nil
        selectedTab = tab
    }

    // MARK: - Lo empujado

    public func path(of tab: AppTab) -> [AppRoute] { paths[tab] ?? [] }

    /// Lo que cambia la pila de SwiftUI: tocar un enlace o volver.
    public func setPath(_ path: [AppRoute], of tab: AppTab) {
        paths[tab] = path
    }

    /// Empujar una pantalla, en la pestaña visible si no se dice otra.
    public func open(_ route: AppRoute, in tab: AppTab? = nil) {
        paths[tab ?? selectedTab, default: []].append(route)
    }

    // MARK: - El entreno en curso

    /// Si el entreno está en la pila de Entrenar, aunque tenga una ficha encima.
    public var isWorkoutOpen: Bool { path(of: .routines).contains(.workout) }

    /// Pone el entreno justo encima de Entrenar, o lo quita con lo que tenga encima: al terminar, y
    /// también si se termina en el reloj, se vuelve a Entrenar.
    public func showWorkout(_ isPresented: Bool) {
        guard isPresented != isWorkoutOpen else { return }
        paths[.routines] = isPresented ? [.workout] : nil
    }
}
