import XCTest

/// La ficha de un ejercicio (#138): la gráfica se toca, cambiar de medida conserva el punto y una sesión se
/// abre encima.
final class ExerciseTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTocarUnPuntoYCambiarDeMedida() {
        let app = XCUIApplication.launchDemo(.longBubbles, arguments: [LaunchArgument.screen.rawValue, ExerciseDemoScreen.exercise.rawValue])
        let chart = app.descendants(matching: .any)[AccessibilityID.exerciseChart].firstMatch
        XCTAssertTrue(chart.appears(timeout: 20))
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de peso"), chart.label)

        // Cerca del borde derecho, la última sesión.
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        XCTAssertTrue(waitForValue(of: chart, containing: "60 kg"), "Tocar enseña la sesión")

        app.buttons[AccessibilityID.exerciseMeasure("totalReps")].tap()
        XCTAssertTrue(waitForValue(of: chart, containing: "28 reps"), "Cambiar de medida conserva el punto")
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de repeticiones totales"), chart.label)
        XCTAssertTrue(app.buttons[AccessibilityID.exerciseMeasure("totalReps")].isSelected)
    }

    @MainActor
    func testDeUnaSesionSeVuelveALaFicha() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.exercise)
        let session = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.exerciseSessionPrefix)).firstMatch
        XCTAssertTrue(session.appears(timeout: 20))
        app.swipeUp()
        session.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.sessionEdit].appears(timeout: 10), "Se abre el detalle de la sesión")
        XCTAssertTrue(app.tabBars.buttons["Entrenar"].isSelected, "No cambia de pestaña")
        app.swipeBack()
        XCTAssertTrue(app.header("Press Banca").appears(timeout: 10), "Se vuelve a la ficha")
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, containing text: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value CONTAINS %@", text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }
}
