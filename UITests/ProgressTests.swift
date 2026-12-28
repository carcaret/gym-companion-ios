import XCTest

/// Progreso y Todos los ejercicios (#137): lo que dice VoiceOver del cuerpo, los filtros, el buscador y el
/// camino al catálogo.
final class ProgressTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// El dibujo es un solo elemento, con su frase; el dato exacto de cada grupo está en su barra.
    @MainActor
    func testElCuerpoSeLeeEnUnaFrase() {
        let app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.progress)
        let body = app.images[AccessibilityID.progressBody]
        XCTAssertTrue(body.appears(timeout: 20))
        XCTAssertTrue(body.label.hasPrefix("Más trabajo: "), body.label)
        XCTAssertTrue(body.label.contains(" por semana. Menos: "), body.label)
    }

    @MainActor
    func testFiltrosYBuscador() {
        let app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.allExercises)
        let bench = app.buttons[AccessibilityID.allExercisesRow("press_banca")]
        let overhead = app.buttons[AccessibilityID.allExercisesRow("press_militar")]
        XCTAssertTrue(bench.appears(timeout: 20))

        let former = app.buttons[AccessibilityID.allExercisesFilter("Antiguos")]
        former.tap()
        XCTAssertTrue(bench.waitForNonExistence(timeout: 5), "Press Banca está en una rutina")
        XCTAssertTrue(former.isSelected)
        XCTAssertTrue(overhead.label.contains("Última vez, "), overhead.label)
        former.tap()
        XCTAssertTrue(bench.appears(timeout: 5), "Tocar otra vez el filtro lo quita")

        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("jalon")
        XCTAssertTrue(bench.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons[AccessibilityID.allExercisesRow("jalon_al_pecho")].exists, "Se busca sin tildes")
    }

    /// Volver de la ficha deja el filtro como estaba.
    @MainActor
    func testLaFichaConservaElFiltro() {
        let app = XCUIApplication.launchDemo(screen: ProgressDemoScreen.allExercises)
        let filter = app.buttons[AccessibilityID.allExercisesFilter("Día 3")]
        XCTAssertTrue(filter.appears(timeout: 20))
        filter.tap()
        app.buttons[AccessibilityID.allExercisesRow("press_banca")].tap()
        XCTAssertTrue(app.header("Press Banca").appears(timeout: 10))
        app.swipeBack()
        XCTAssertTrue(filter.appears(timeout: 10))
        XCTAssertTrue(filter.isSelected)
    }
}
