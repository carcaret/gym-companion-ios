import XCTest

/// Las pantallas compartidas (`AppRoute`): se llega a cada una desde cualquier pestaña, con la nube en
/// la barra, y se vuelve deslizando, también con cabecera propia (#133).
final class RoutesTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDesdeEntrenar() { checkRoutes(tab: "routines", button: "Entrenar") { $0.buttons[AccessibilityID.startWorkout] } }

    @MainActor
    func testDesdeHistorial() { checkRoutes(tab: "history", button: "Historial") { $0.navigationBars["Historial"] } }

    @MainActor
    func testDesdeProgreso() { checkRoutes(tab: "progress", button: "Progreso") { $0.navigationBars["Progreso"] } }

    /// Salir del entreno no lo termina: se vuelve deslizando y se sigue desde Entrenar.
    @MainActor
    func testSalirDelEntrenoYSeguir() {
        let app = XCUIApplication.launchDemo(screen: WorkoutDemoScreen.workout)
        XCTAssertTrue(app.buttons[AccessibilityID.finishWorkout].appears(timeout: 20))
        app.swipeBack()
        let resume = app.buttons[AccessibilityID.resumeWorkout]
        XCTAssertTrue(resume.appears(timeout: 10), "Volver tiene que dejar el entreno en curso")
        resume.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.finishWorkout].appears(timeout: 10), "Seguir vuelve al entreno")
    }

    /// `tab`, el nombre de `-pestana`; `button`, su pestaña, y `entry`, algo de su pantalla de entrada.
    @MainActor
    private func checkRoutes(tab: String, button: String, entry: (XCUIApplication) -> XCUIElement) {
        // Todos los ejercicios y, desde ahí, la ficha de uno.
        var app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.allExercises, tab: tab)
        checkRoute(app, app.navigationBars["Todos los ejercicios"], button: button)
        app.buttons[AccessibilityID.allExercisesRow("press_banca")].tap()
        checkRoute(app, app.header("Press Banca"), button: button)
        app.swipeBack()
        XCTAssertTrue(app.navigationBars["Todos los ejercicios"].appears(timeout: 10), "Deslizar cierra solo la ficha")
        app.swipeBack()
        XCTAssertTrue(entry(app).appears(timeout: 10), "Deslizar vuelve a \(button)")

        app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.group, tab: tab)
        checkRoute(app, app.header("Femoral y glúteo"), button: button)
        app.swipeBack()
        XCTAssertTrue(entry(app).appears(timeout: 10), "Deslizar vuelve a \(button)")

        app = XCUIApplication.launchDemo(screen: MonthDemoScreen.month, tab: tab)
        checkRoute(app, app.staticTexts["Resumen del mes"], button: button)
        app.swipeBack()
        XCTAssertTrue(entry(app).appears(timeout: 10), "Deslizar vuelve a \(button)")
    }

    @MainActor
    private func checkRoute(_ app: XCUIApplication, _ screen: XCUIElement, button: String) {
        XCTAssertTrue(screen.appears(timeout: 20), app.debugDescription)
        XCTAssertTrue(app.tabBars.buttons[button].isSelected, "Se abre dentro de \(button)")
        let indicator = app.buttons[AccessibilityID.syncIndicator]
        XCTAssertTrue(indicator.appears(timeout: 5) && indicator.isHittable, "Falta la nube")
    }
}
