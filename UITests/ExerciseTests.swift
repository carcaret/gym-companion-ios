import XCTest

/// La ficha de un ejercicio (#138): se abre en las últimas sesiones, la gráfica se toca, cambiar de
/// pestaña conserva la sesión y una sesión se abre encima.
final class ExerciseTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTocarUnPuntoYCambiarDeMedida() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.exercise)
        let weight = app.buttons[AccessibilityID.exerciseMeasure("weight")]
        XCTAssertTrue(weight.appears(timeout: 20))
        weight.tap()
        let chart = app.descendants(matching: .any)[AccessibilityID.exerciseChart].firstMatch
        XCTAssertTrue(chart.appears(timeout: 20))
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de peso"), chart.label)

        // La primera y, cerca del borde derecho, la última sesión.
        let shown = chart.value as? String
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        XCTAssertNotEqual(chart.value as? String, shown, "Tocar cambia la sesión")
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        XCTAssertTrue(waitForValue(of: chart, containing: "60 kg"), "Tocar enseña la sesión")

        app.buttons[AccessibilityID.exerciseMeasure("e1RM")].tap()
        let title = app.staticTexts[AccessibilityID.exerciseShownTitle]
        XCTAssertTrue(waitForLabel(of: title, "e1RM 80 kg"), title.label)
        XCTAssertTrue(waitForValue(of: chart, containing: "60 kg"), "Cambiar de medida conserva la sesión")
        XCTAssertTrue(chart.label.hasPrefix("Gráfica de máximo estimado"), chart.label)
        XCTAssertTrue(app.buttons[AccessibilityID.exerciseMeasure("e1RM")].isSelected)
    }

    /// Arrastrar de lado recorre los puntos y no vuelve a la pantalla de antes, que en iOS 26 se desliza desde
    /// cualquier sitio; hacia arriba, desplaza.
    @MainActor
    func testArrastrarPorLaGrafica() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.exercise)
        let weight = app.buttons[AccessibilityID.exerciseMeasure("weight")]
        XCTAssertTrue(weight.appears(timeout: 20))
        weight.tap()
        let chart = app.descendants(matching: .any)[AccessibilityID.exerciseChart].firstMatch
        XCTAssertTrue(chart.appears(timeout: 20))
        func drag(from start: CGVector, to end: CGVector) {
            chart.coordinate(withNormalizedOffset: start).press(forDuration: 0.05, thenDragTo: chart.coordinate(withNormalizedOffset: end))
        }

        drag(from: CGVector(dx: 0.3, dy: 0.5), to: CGVector(dx: 0.95, dy: 0.5))
        XCTAssertTrue(waitForValue(of: chart, containing: "60 kg"), "Llega a la última sesión")
        XCTAssertTrue(app.header("Press Banca").exists, "No vuelve a la pantalla de antes")

        let before = chart.frame.minY
        drag(from: CGVector(dx: 0.5, dy: 0.9), to: CGVector(dx: 0.5, dy: -0.6))
        XCTAssertLessThan(chart.frame.minY, before, "La pantalla se sigue desplazando")
    }

    /// Desde el borde izquierdo se vuelve también a la altura de las barras, aunque arrastrar por ellas las
    /// recorra (2026-12-31).
    @MainActor
    func testDesdeElBordeSeVuelveALaAlturaDeLasBarras() {
        let app = XCUIApplication.launchDemo(screen: RoutinesDemoScreen.day1)
        let row = app.buttons[AccessibilityID.plannedExercise("press_banca")]
        XCTAssertTrue(row.appears(timeout: 20))
        row.tap()
        let bar = app.descendants(matching: .any)[AccessibilityID.stripBar(0)].firstMatch
        XCTAssertTrue(bar.appears(timeout: 10))
        app.swipeBack(at: bar.frame.midY / app.frame.height)
        XCTAssertTrue(app.header("Día 1").appears(timeout: 10), "Se vuelve al día")
    }

    /// Se entra en lo que falta (`DemoData`: 60 kg · 10·10·8), y tocar otra barra enseña la suya.
    @MainActor
    func testSeAbreEnLasUltimasYSeTocaUnaBarra() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.exercise)
        let title = app.staticTexts[AccessibilityID.exerciseShownTitle]
        XCTAssertTrue(title.appears(timeout: 20))
        XCTAssertEqual(title.label, "Te faltan 2 reps")
        XCTAssertTrue(app.buttons[AccessibilityID.exerciseRecent].isSelected)
        XCTAssertFalse(app.buttons[AccessibilityID.exerciseMeasure("totalReps")].exists, "Con peso no se ofrecen las reps totales")

        app.descendants(matching: .any)[AccessibilityID.stripBar(4)].firstMatch.tap()
        XCTAssertTrue(waitForLabel(of: title, "Objetivo cumplido"), title.label)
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
    private func waitForLabel(of element: XCUIElement, _ text: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, containing text: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value CONTAINS %@", text), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }
}
