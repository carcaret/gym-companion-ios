import XCTest

/// PRUEBA de usar y tirar: el gesto de ordenar manteniendo pulsado.
final class ReorderSpikeTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor private func start() -> XCUIApplication {
        let app = XCUIApplication.launchDemo()
        app.startWorkout()
        XCTAssertTrue(card(app, "press_banca").appears(timeout: 10))
        return app
    }

    @MainActor private func card(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.buttons[AccessibilityID.card(id)].firstMatch
    }

    @MainActor private func drag(_ element: XCUIElement, by points: CGFloat) {
        let from = element.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        from.press(forDuration: 0.9, thenDragTo: from.withOffset(CGVector(dx: 0, dy: points)), withVelocity: 120, thenHoldForDuration: 0.8)
    }

    @MainActor func test1AbiertaHaciaAbajo() {
        let app = start()
        card(app, "press_banca").tap()
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
        drag(card(app, "press_banca"), by: 145)
        capture(app, "1-abierta-abajo")
        XCTAssertLessThan(card(app, "jalon_al_pecho").frame.minY, card(app, "press_banca").frame.minY, "Baja dos puestos")
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado", "Sigue abierta")
    }

    @MainActor func test2CerradaConOtraAbiertaEncima() {
        let app = start()
        card(app, "press_banca").tap()
        drag(card(app, "curl_biceps"), by: -75)
        capture(app, "2-cerrada-arriba")
        XCTAssertLessThan(card(app, "curl_biceps").frame.minY, card(app, "press_banca").frame.minY)
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
    }

    @MainActor func test3MantenerSinMoverNoHaceNada() {
        let app = start()
        card(app, "curl_biceps").press(forDuration: 1.2)
        capture(app, "3-sin-mover")
        XCTAssertEqual(card(app, "curl_biceps").value as? String, "Plegado", "Soltar no cuenta como toque")
        XCTAssertLessThan(card(app, "press_banca").frame.minY, card(app, "curl_biceps").frame.minY)
        XCTAssertLessThan(card(app, "curl_biceps").frame.minY, card(app, "jalon_al_pecho").frame.minY)
    }

    @MainActor func test4DesplazarYDeslizarSiguenIgual() {
        let app = start()
        card(app, "press_banca").tap()
        let before = card(app, "press_banca").frame.minY
        app.swipeUp()
        XCTAssertNotEqual(card(app, "press_banca").frame.minY, before, "La lista se desplaza")
        app.swipeDown()
        card(app, "press_banca").tap()
        card(app, "curl_biceps").swipeRight()
        XCTAssertTrue(app.buttons["Saltar"].firstMatch.appears(timeout: 5))
        capture(app, "4-deslizar")
    }

    @MainActor func test5MantenerEnUnBotonDeDentro() {
        let app = start()
        card(app, "press_banca").tap()
        let plus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weight-plus'")).firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        let field = app.textFields.firstMatch
        let before = field.value as? String
        drag(plus, by: 145)
        capture(app, "5-desde-el-boton")
        XCTAssertEqual(app.textFields.firstMatch.value as? String, before, "Arrastrar desde + no cambia el peso")
        XCTAssertLessThan(card(app, "jalon_al_pecho").frame.minY, card(app, "press_banca").frame.minY)
    }

    @MainActor func test6MantenerElBotonSinMoverNoSuma() {
        let app = start()
        card(app, "press_banca").tap()
        let plus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weight-plus'")).firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        let before = app.textFields.firstMatch.value as? String
        plus.press(forDuration: 1.2)
        XCTAssertEqual(app.textFields.firstMatch.value as? String, before)
        plus.tap()
        XCTAssertNotEqual(app.textFields.firstMatch.value as? String, before, "Un toque normal sigue sumando")
    }

    @MainActor func test7ConLaListaDesplazada() {
        let app = start()
        card(app, "press_banca").tap()
        app.swipeUp()
        drag(card(app, "prensa"), by: -140)
        capture(app, "7-desplazada")
        XCTAssertLessThan(card(app, "prensa").frame.minY, card(app, "sentadilla").frame.minY)
    }
}
