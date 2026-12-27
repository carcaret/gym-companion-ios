import XCTest

/// Las capturas de Entrenar (#134): los tres días y una rutina vacía. Con «Seguir» y con el otro aspecto,
/// en `ScreensScreenshotTests`; la letra grande va también aquí, y no solo en `DynamicTypeTests`, para el CI corto.
final class TodayScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLosTresDias() {
        let app = XCUIApplication.launchDemo()
        XCTAssertTrue(app.header("Día 2").appears(timeout: 20))
        for day in 1...3 {
            app.buttons[AccessibilityID.routine("DIA\(day)")].tap()
            XCTAssertTrue(app.header("Día \(day)").appears(timeout: 10))
            capture(app, "11-entrenar-dia-\(day)")
        }
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        XCTAssertTrue(app.header("Día 2").appears(timeout: 20))
        capture(app, "11-entrenar-letra-grande")
    }

    @MainActor
    func testRutinaVacia() {
        let app = XCUIApplication.launchDemo(screen: RoutinesDemoScreen.empty)
        XCTAssertTrue(app.staticTexts["Empieza el entreno y añade ejercicios"].appears(timeout: 20))
        capture(app, "11-entrenar-vacia")
    }
}
