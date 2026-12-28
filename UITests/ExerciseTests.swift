import XCTest

/// La ficha de un ejercicio (#138): se abre en las últimas sesiones, la gráfica se toca, cambiar de
/// medida conserva el punto y una sesión se abre encima.
final class ExerciseTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTocarUnPuntoYCambiarDeMedida() {
        let app = XCUIApplication.launchDemo(.longBubbles, arguments: [LaunchArgument.screen.rawValue, ExerciseDemoScreen.exercise.rawValue])
        let weight = app.buttons[AccessibilityID.exerciseMeasure("weight")]
        XCTAssertTrue(weight.appears(timeout: 20))
        weight.tap()
        let chart = app.descendants(matching: .any)[AccessibilityID.exerciseChart].firstMatch
        XCTAssertTrue(chart.appears(timeout: 20))
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de peso"), chart.label)

        // Cerca del borde derecho, la última sesión.
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        XCTAssertTrue(waitForValue(of: chart, containing: "60 kg"), "Tocar enseña la sesión")

        app.buttons[AccessibilityID.exerciseMeasure("e1RM")].tap()
        XCTAssertTrue(waitForValue(of: chart, containing: "e1RM: 80 kg"), "Cambiar de medida conserva el punto")
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de máximo estimado"), chart.label)
        XCTAssertTrue(app.buttons[AccessibilityID.exerciseMeasure("e1RM")].isSelected)
    }

    /// Se entra en lo que falta (`DemoData`: 60 kg · 10·10·8), y tocar otra barra enseña la suya.
    @MainActor
    func testSeAbreEnLasUltimasYSeTocaUnaBarra() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.exercise)
        let title = app.staticTexts[AccessibilityID.exerciseRecentTitle]
        XCTAssertTrue(title.appears(timeout: 20))
        XCTAssertEqual(title.label, "Te faltan 2 reps")
        XCTAssertTrue(app.buttons[AccessibilityID.exerciseRecent].isSelected)
        XCTAssertFalse(app.buttons[AccessibilityID.exerciseMeasure("totalReps")].exists, "Con peso no se ofrecen las reps totales")

        app.descendants(matching: .any)[AccessibilityID.stripBar(4)].firstMatch.tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Objetivo cumplido"), object: title)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 5), .completed, title.label)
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
