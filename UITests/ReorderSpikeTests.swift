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

    /// Donde empieza la lista: se mide al empezar, con la primera tarjeta en su sitio.
    @MainActor private func listTop(_ app: XCUIApplication) -> CGFloat { card(app, "press_banca").frame.midY - 34 }

    /// Arrastra hasta el centro del puesto `slot` de la lista encogida.
    @MainActor private func drag(_ app: XCUIApplication, _ element: XCUIElement, toSlot slot: Int, top: CGFloat) {
        let from = element.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        let distance = top + (CGFloat(slot) + 0.5) * 68 - from.screenPoint.y
        from.press(forDuration: 0.9, thenDragTo: from.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: 160, thenHoldForDuration: 0.8)
    }

    @MainActor func test1AbiertaHaciaAbajo() {
        let app = start()
        let top = listTop(app)
        card(app, "press_banca").tap()
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
        drag(app, card(app, "press_banca"), toSlot: 2, top: top)
        capture(app, "1-abierta-abajo")
        XCTAssertLessThan(card(app, "jalon_al_pecho").frame.minY, card(app, "press_banca").frame.minY, "Baja dos puestos")
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado", "Sigue abierta")
    }

    @MainActor func test2CerradaConOtraAbiertaEncima() {
        let app = start()
        let top = listTop(app)
        card(app, "press_banca").tap()
        drag(app, card(app, "curl_biceps"), toSlot: 0, top: top)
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
        let top = listTop(app)
        card(app, "press_banca").tap()
        let plus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weight-plus'")).firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        let field = app.textFields.firstMatch
        let before = field.value as? String
        drag(app, plus, toSlot: 2, top: top)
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
        let top = listTop(app)
        card(app, "press_banca").tap()
        app.swipeUp()
        drag(app, card(app, "prensa"), toSlot: 3, top: top)
        capture(app, "7-desplazada")
        XCTAssertLessThan(card(app, "prensa").frame.minY, card(app, "sentadilla").frame.minY)
    }

    @MainActor func test8DesdeElBotonHastaElUltimoPuesto() {
        let app = start()
        let top = listTop(app)
        card(app, "press_banca").tap()
        let plus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weight-plus'")).firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        drag(app, plus, toSlot: 6, top: top)
        capture(app, "8-al-ultimo")
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.cardPrefix))
        XCTAssertEqual(rows.element(boundBy: 0).identifier, AccessibilityID.card("curl_biceps"))
        app.swipeUp()
        XCTAssertLessThan(card(app, "gemelos").frame.minY, card(app, "press_banca").frame.minY, "Se queda la última")
    }

    @MainActor func test9DesdeElBotonHastaElPrimeroNoCambiaNada() {
        let app = start()
        let top = listTop(app)
        card(app, "press_banca").tap()
        let plus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'weight-plus'")).firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        drag(app, plus, toSlot: 0, top: top)
        capture(app, "9-al-primero")
        XCTAssertLessThan(card(app, "press_banca").frame.minY, card(app, "curl_biceps").frame.minY)
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
    }
}
