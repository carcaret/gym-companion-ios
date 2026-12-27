import XCTest

/// La pantalla de bloqueo y la Dynamic Island (#142) en su pantalla de muestra, con las piezas que pinta la
/// extensión.
final class LiveActivityScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testActividad() { captureActivity("97-actividad") }

    @MainActor
    func testActividadConLetraGrande() {
        captureActivity("97-actividad-letra-grande", arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
    }

    @MainActor
    private func captureActivity(_ name: String, arguments: [String] = []) {
        let app = XCUIApplication.launchDemo(.liveActivity, arguments: arguments)
        XCTAssertTrue(app.buttons["Seguir"].firstMatch.appears(timeout: 20), "Falta «Seguir», descansando")
        capture(app, "\(name)-1")
        app.swipeUp()
        capture(app, "\(name)-2")
        app.swipeUp()
        capture(app, "\(name)-3")
        XCTAssertTrue(app.buttons["Descansar"].firstMatch.exists, "Falta «Descansar», sin descanso")
    }
}
