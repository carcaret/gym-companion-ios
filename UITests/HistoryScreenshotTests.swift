import XCTest

/// Las capturas del Historial (#136): el mes, la lista, el año, el detalle y la letra grande.
final class HistoryScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testMesYLista() {
        let app = XCUIApplication.launchDemo(screen: HistoryDemoScreen.history)
        XCTAssertTrue(app.staticTexts[AccessibilityID.calendarTitle].appears(timeout: 20))
        capture(app, "20-historial-mes")
        app.showHistorySessions()
        capture(app, "20-historial-sesiones")
    }

    @MainActor
    func testAno() {
        let app = XCUIApplication.launchDemo(screen: HistoryDemoScreen.year)
        XCTAssertTrue(app.buttons[AccessibilityID.calendarMonth(1)].appears(timeout: 20))
        capture(app, "20-historial-ano")
    }

    @MainActor
    func testDetalle() {
        let app = XCUIApplication.launchDemo(screen: HistoryDemoScreen.session)
        let card = app.buttons[AccessibilityID.card("press_banca")].firstMatch
        XCTAssertTrue(card.appears(timeout: 20))
        capture(app, "21-historial-sesion")
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: [
            LaunchArgument.screen.rawValue, HistoryDemoScreen.history.rawValue,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
        ])
        XCTAssertTrue(app.staticTexts[AccessibilityID.calendarTitle].appears(timeout: 20))
        capture(app, "80-letra-grande-historial")
        app.buttons[AccessibilityID.calendarSpan("year")].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.calendarMonth(1)].appears(timeout: 10))
        capture(app, "80-letra-grande-historial-ano")
        app.showHistorySessions()
        capture(app, "80-letra-grande-historial-sesiones")
    }
}
