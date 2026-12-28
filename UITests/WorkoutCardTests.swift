import XCTest

/// La tarjeta del entreno y el descanso (#135), con el dedo: teclear, el − / + sobre lo elegido, mantener
/// pulsada una casilla y la barra de abajo. Ordenar, en `ReorderTests`, y las cuentas, en los tests del
/// modelo.
final class WorkoutCardTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// El primer toque elige y el segundo abre el teclado. El descanso queda encima de él.
    @MainActor
    func testTeclearElPesoLasRepsYLaNota() {
        let app = launchOpenCard()
        let weight = app.buttons[AccessibilityID.parameter(.weight, .field)].firstMatch
        weight.tap()
        type("61", in: app.textFields[AccessibilityID.weightInput])
        XCTAssertLessThanOrEqual(app.buttons[AccessibilityID.workoutRest].frame.maxY, app.keyboards.firstMatch.frame.minY + 1,
                                 "El teclado tapa el descanso")

        let second = series(app, 1)
        second.tap()
        wait(for: second, "isSelected == true")
        XCTAssertEqual(weight.value as? String, "61 kilos", "Tocar otra cosa aplica lo tecleado")
        second.tap()
        type("7", in: app.textFields[AccessibilityID.seriesInput(1)])

        // La nota, que también se aplica al salir.
        let note = app.descendants(matching: .any)[AccessibilityID.exerciseNote].firstMatch
        note.tap()
        note.typeText(" y codos cerrados")
        wait(for: second, "value BEGINSWITH '7 repeticiones'")
        // Tocar fuera cierra el teclado, que tapa los botones; la serie sigue elegida.
        app.staticTexts[AccessibilityID.headerTitle].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        app.buttons[AccessibilityID.parameter(.series, .plus)].firstMatch.tap()
        wait(for: second, "value BEGINSWITH '8 repeticiones'")
        XCTAssertTrue((note.value as? String)?.contains("codos cerrados") == true, "\(note.value ?? "")")
    }

    /// Mantener una casilla abre su menú y no levanta la tarjeta; duplicada y quitada, vuelve a haber tres.
    @MainActor
    func testMantenerPulsadaUnaCasillaDuplicaYQuita() {
        let app = launchOpenCard()
        series(app, 1).press(forDuration: 1.2)
        let duplicate = app.buttons["Duplicar serie 2"].firstMatch
        XCTAssertTrue(duplicate.appears(timeout: 5), "Mantener pulsada una casilla tiene que abrir su menú")
        capture(app, "18-hoy-menu-de-una-serie")
        duplicate.tap()
        let fourth = series(app, 3)
        XCTAssertTrue(fourth.appears(timeout: 5))
        wait(for: series(app, 2), "isSelected == true")
        XCTAssertTrue(app.staticTexts["Antes, 3 series"].exists)
        XCTAssertLessThan(app.buttons[AccessibilityID.card("press_banca")].firstMatch.frame.minY,
                          app.buttons[AccessibilityID.card("curl_biceps")].firstMatch.frame.minY, "La tarjeta sigue en su sitio")

        fourth.press(forDuration: 1.2)
        let remove = app.buttons["Quitar serie 4"].firstMatch
        XCTAssertTrue(remove.appears(timeout: 5))
        remove.tap()
        XCTAssertTrue(fourth.waitForNonExistence(timeout: 5))
    }

    /// Un toque lo empieza y otro lo para. Mientras se entrena no sale la nube, y al salir vuelve.
    @MainActor
    func testElDescansoSeEmpiezaYSePara() {
        let app = launchOpenCard()
        XCTAssertFalse(app.buttons[AccessibilityID.syncIndicator].exists, "En el entreno no va la nube")
        let rest = app.buttons[AccessibilityID.workoutRest]
        XCTAssertEqual(rest.label, "Descanso")
        rest.tap()
        wait(for: rest, "label == 'Seguir' AND value CONTAINS 'de 1:30'")
        rest.tap()
        wait(for: rest, "label == 'Descanso'")

        app.swipeBack()
        XCTAssertTrue(app.buttons[AccessibilityID.resumeWorkout].appears(timeout: 10))
        XCTAssertTrue(app.buttons[AccessibilityID.syncIndicator].firstMatch.appears(timeout: 5))
    }

    /// «Ver ficha» la empuja encima del entreno, y al volver sigue todo como estaba.
    @MainActor
    func testVerLaFichaYVolverAlEntreno() {
        let app = launchOpenCard()
        let link = app.buttons[AccessibilityID.openExercise].firstMatch
        app.reveal(link, above: app.buttons[AccessibilityID.workoutRest])
        capture(app, "19-entreno-ver-ficha")
        link.tap()
        XCTAssertTrue(app.header("Press Banca").appears(timeout: 10), "Se abre la ficha")
        XCTAssertFalse(app.buttons[AccessibilityID.finishWorkout].isHittable, "La ficha tapa el entreno")
        app.swipeBack()
        XCTAssertTrue(app.buttons[AccessibilityID.finishWorkout].appears(timeout: 10), "Se vuelve al entreno")
        XCTAssertTrue(series(app, 0).exists, "Con la tarjeta abierta")
    }

    @MainActor
    private func launchOpenCard() -> XCUIApplication {
        let app = XCUIApplication.launchDemo(screen: WorkoutDemoScreen.open)
        XCTAssertTrue(series(app, 0).appears(timeout: 20))
        return app
    }

    @MainActor
    private func series(_ app: XCUIApplication, _ index: Int) -> XCUIElement {
        app.descendants(matching: .any)[AccessibilityID.series(index)].firstMatch
    }

    @MainActor
    private func type(_ text: String, in field: XCUIElement) {
        XCTAssertTrue(field.appears(timeout: 5), "No se abre el teclado")
        // El campo se abre con su valor y el cursor al final: primero se borra.
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + text)
    }

    @MainActor
    private func wait(for element: XCUIElement, _ condition: String) {
        wait(for: [expectation(for: NSPredicate(format: condition), evaluatedWith: element)], timeout: 5)
    }
}
