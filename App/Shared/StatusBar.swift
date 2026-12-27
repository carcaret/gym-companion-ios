import Presentation
import SwiftUI
import UIKit
import ViewModels

extension View {
    /// La hora y la batería de una pantalla con cabecera propia (`Look.statusBar`), mientras la cabecera
    /// esté debajo: si se desplaza y se va, vuelven a ir claras, como en el resto de la app.
    func statusBar(_ tone: StatusBarTone) -> some View {
        modifier(StatusBarModifier(tone: tone))
    }
}

private struct StatusBarModifier: ViewModifier {
    /// Hasta dónde llegan la hora y la batería, contando desde arriba.
    private nonisolated static let statusBarBottom: CGFloat = 44

    let tone: StatusBarTone
    @State private var id = UUID()
    @State private var isOnScreen = false
    @State private var isBehindStatusBar = true

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY > Self.statusBarBottom } action: { isBehindStatusBar = $0 }
            .onAppear { isOnScreen = true }
            .onDisappear {
                isOnScreen = false
                StatusBar.shared.request(nil, for: id)
            }
            .onChange(of: request, initial: true) { _, request in StatusBar.shared.request(request, for: id) }
    }

    private var request: StatusBarTone? { isOnScreen && isBehindStatusBar ? tone : nil }
}

/// Quién pone la hora y la batería en oscuro. En iOS 26 SwiftUI no deja: `toolbarColorScheme` cambia
/// los botones de la barra, pero no la barra de estado, y `preferredColorScheme` cambiaría la app entera.
/// UIKit se lo pregunta a la ventana de más arriba: una transparente encima de la app, que no recibe
/// toques ni la ve VoiceOver, y que solo existe desde que una pantalla lo pide en oscuro (con «sobrio»,
/// nunca).
@MainActor
private final class StatusBar {
    static let shared = StatusBar()

    private var requests = StatusBarRequests<UUID>()
    private var window: UIWindow?
    private let controller = StatusBarViewController()

    func request(_ tone: StatusBarTone?, for id: UUID) {
        requests.set(tone, for: id)
        // Sin que nadie lo pida, claras: la app va siempre en oscuro.
        controller.tone = requests.tone ?? .light
        if window == nil, controller.tone == .dark { window = makeWindow() }
    }

    private func makeWindow() -> UIWindow? {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return nil }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .normal + 1
        window.backgroundColor = .clear
        window.isUserInteractionEnabled = false
        window.accessibilityElementsHidden = true
        window.rootViewController = controller
        // Visible sin ser la principal: el teclado y los diálogos siguen siendo de la app.
        window.isHidden = false
        return window
    }
}

private final class StatusBarViewController: UIViewController {
    var tone = StatusBarTone.light {
        didSet { if tone != oldValue { setNeedsStatusBarAppearanceUpdate() } }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        switch tone {
        case .light: .lightContent
        case .dark: .darkContent
        }
    }
}
