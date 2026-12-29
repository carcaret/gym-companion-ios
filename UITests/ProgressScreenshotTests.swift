import XCTest

/// Las capturas de Progreso (#137): la pantalla, un grupo, sus ejercicios, cada filtro de Todos los ejercicios, el
/// catálogo y la letra grande.
final class ProgressScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testProgreso() {
        let app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.progress)
        captureProgress(app, "")
    }

    @MainActor
    func testTodosLosEjercicios() {
        let app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.allExercises)
        XCTAssertTrue(app.buttons[AccessibilityID.allExercisesRow("press_banca")].appears(timeout: 20))
        capture(app, "44-ejercicios-todos")
        for title in ["Día 1", "Día 2", "Día 3", "Antiguos"] {
            let filter = app.buttons[AccessibilityID.allExercisesFilter(title)]
            filter.tap()
            XCTAssertTrue(filter.isSelected)
            capture(app, "44-ejercicios-\(title)")
        }
        app.buttons[AccessibilityID.catalogButton].tap()
        XCTAssertTrue(app.navigationBars["Ejercicios"].appears(timeout: 10))
        capture(app, "50-catalogo")
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: [
            LaunchArgument.screen.rawValue, ProgressDemoScreen.progress.rawValue,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
        ])
        captureProgress(app, "80-letra-grande-")
        app.openAllExercises()
        capture(app, "80-letra-grande-44-ejercicios")
        app.buttons[AccessibilityID.catalogButton].tap()
        XCTAssertTrue(app.navigationBars["Ejercicios"].appears(timeout: 10))
        capture(app, "80-letra-grande-50-catalogo")
    }

    /// La entrada, un grupo en su pantalla y, de vuelta y más abajo, los ejercicios desplegados.
    @MainActor
    private func captureProgress(_ app: XCUIApplication, _ prefix: String) {
        XCTAssertTrue(app.images[AccessibilityID.progressBody].appears(timeout: 20))
        capture(app, "\(prefix)40-progreso")
        let group = app.buttons[AccessibilityID.statsGroup("Pecho")]
        app.reveal(group)
        group.tap()
        XCTAssertTrue(app.header("Pecho").appears(timeout: 10))
        capture(app, "\(prefix)43-progreso-grupo")
        app.swipeBack()
        let expand = app.buttons[AccessibilityID.statsExercises]
        app.reveal(expand)
        expand.tap()
        app.reveal(app.buttons[AccessibilityID.allExercises])
        capture(app, "\(prefix)42-progreso-ejercicios")
    }
}
