import XCTest

/// El teclado se cierra al tocar fuera de un campo y, en los ajustes (un `Form`), al desplazar. Con
/// él abierto la barra de pestañas queda tapada (visto en el iPhone en Ajustes).
final class KeyboardTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Los ajustes son un `Form`: como en los formularios de iOS, el teclado se cierra al desplazar
    /// (o con la tecla de retorno, `SettingsTests`), no al tocar una fila, donde el reconocedor de
    /// la ventana no actúa (decisión del usuario, 2026-10-26). Con algo escrito sin guardar, ese
    /// mismo gesto no cierra la hoja (`SettingsModel.hasUnsavedChanges`); su X pregunta y, al
    /// descartar, la cierra, y la barra de pestañas vuelve a responder.
    @MainActor
    func testDesplazarCierraElTecladoEnAjustes() {
        let app = openSettingsWithKeyboard()
        app.textFields[AccessibilityID.settingsRepository].typeText("usuario/repo")
        // Desde la cabecera de la sección (no desde un campo) hasta abajo, por encima del teclado:
        // con `.interactively` el teclado sigue al dedo y se cierra.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
            .press(forDuration: 0, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "El teclado sigue abierto")
        XCTAssertTrue(app.navigationBars["Sincronización"].exists, "Deslizar cerró la hoja con algo sin guardar")
        app.buttons[AccessibilityID.settingsClose].tap()
        let discard = app.buttons["Descartar cambios"].firstMatch
        XCTAssertTrue(discard.appears(timeout: 5), "Con algo sin guardar, la X pregunta")
        discard.tap()
        XCTAssertTrue(app.navigationBars["Sincronización"].waitForNonExistence(timeout: 5), "La hoja sigue abierta")
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(app.navigationBars["Historial"].appears(timeout: 5))
        app.tabBars.buttons["Entrenar"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.startWorkout].appears(timeout: 5))
    }

    /// También en una pantalla que es una lista (el catálogo): tocar fuera del buscador lo cierra.
    @MainActor
    func testTocarFueraEnUnaLista() {
        let app = XCUIApplication.launchDemo()
        app.tabBars.buttons["Progreso"].tap()
        let catalog = app.buttons[AccessibilityID.catalogButton]
        XCTAssertTrue(catalog.appears(timeout: 10))
        catalog.tap()
        // En una pantalla empujada iOS esconde el buscador: sale al tirar de la lista.
        XCTAssertTrue(app.navigationBars["Ejercicios"].appears(timeout: 10))
        app.collectionViews.firstMatch.swipeDown()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.appears(timeout: 10))
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.appears(timeout: 5), "No se abrió el teclado")
        // La cabecera de la sección, la escriba iOS en mayúsculas o no.
        app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Pecho")).firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "El teclado sigue abierto")
    }

    @MainActor
    private func openSettingsWithKeyboard() -> XCUIApplication {
        let app = XCUIApplication.launchDemo()
        app.openSyncSettings()
        let repository = app.textFields[AccessibilityID.settingsRepository]
        XCTAssertTrue(repository.appears(timeout: 10))
        repository.tap()
        XCTAssertTrue(app.keyboards.firstMatch.appears(timeout: 5), "No se abrió el teclado")
        return app
    }
}
