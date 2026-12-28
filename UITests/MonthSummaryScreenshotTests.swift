import XCTest

/// Las capturas del resumen del mes (#139): uno lleno, uno casi vacío y la letra grande. El de hoy, con los
/// dos aspectos, está también en `ScreensScreenshotTests`.
final class MonthSummaryScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testMesLleno() {
        let app = XCUIApplication.launchDemo(screen: MonthDemoScreen.full)
        XCTAssertTrue(app.staticTexts[AccessibilityID.headerTitle].appears(timeout: 20))
        capture(app, "48-mes-lleno")
    }

    @MainActor
    func testMesCasiVacio() {
        let app = XCUIApplication.launchDemo(screen: MonthDemoScreen.sparse)
        XCTAssertTrue(app.staticTexts["1 entreno"].appears(timeout: 20))
        XCTAssertFalse(app.buttons[AccessibilityID.monthPrevious].isEnabled, "Es el primer mes")
        capture(app, "48-mes-casi-vacio")
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: [
            LaunchArgument.screen.rawValue, MonthDemoScreen.full.rawValue,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
        ])
        XCTAssertTrue(app.staticTexts[AccessibilityID.headerTitle].appears(timeout: 20))
        capture(app, "80-letra-grande-mes")
        app.swipeUp()
        capture(app, "80-letra-grande-mes-final")
    }
}
