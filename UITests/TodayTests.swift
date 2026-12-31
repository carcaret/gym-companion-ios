import XCTest

/// Entrenar (#134): se abre en el día que toca, se mira otro con el selector, cada ejercicio abre su
/// ficha y el botón empieza el entreno o lo sigue. En la demo toca el Día 2.
final class TodayTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSeAbreEnElDiaQueTocaYSeEntiendeConVoiceOver() {
        let app = XCUIApplication.launchDemo()
        XCTAssertTrue(app.header("Día 2").appears(timeout: 20))
        XCTAssertTrue(app.staticTexts["Te toca hoy"].exists)
        XCTAssertTrue(app.buttons[AccessibilityID.routine("DIA2")].isSelected)
        XCTAssertEqual(app.buttons[AccessibilityID.startWorkout].label, "Empezar")

        app.buttons[AccessibilityID.routine("DIA1")].tap()
        XCTAssertTrue(app.header("Día 1").appears(timeout: 10))
        XCTAssertTrue(app.buttons[AccessibilityID.routine("DIA1")].isSelected)
        XCTAssertFalse(app.buttons[AccessibilityID.routine("DIA2")].isSelected)
        XCTAssertFalse(app.staticTexts["Te toca hoy"].exists)

        // Una frase por fila: la etiqueta de color, también dicha.
        let row = app.buttons[AccessibilityID.plannedExercise("press_banca")]
        XCTAssertTrue(row.appears(timeout: 10))
        XCTAssertEqual(row.label, "Press Banca, 60 kilos, 10, 10, 8, faltan 2 repeticiones")

        // Las zonas de toque, de 44 pt como poco.
        for id in [AccessibilityID.routine("DIA1"), AccessibilityID.startWorkout, AccessibilityID.plannedExercise("press_banca")] {
            XCTAssertGreaterThanOrEqual(app.buttons[id].frame.height, minimumTouchTarget, id)
        }
        XCTAssertGreaterThanOrEqual(app.buttons[AccessibilityID.routine("DIA1")].frame.width, minimumTouchTarget)
    }

    /// Los días van en la barra, a la altura de la nube, y ahí siguen al desplazar: se cambia con un solo
    /// toque (2026-12-31). Con letra grande, que es cuando menos caben.
    @MainActor
    func testConLaListaDesplazadaSeCambiaDeDiaDeUnToque() {
        let app = XCUIApplication.launchDemo(.longWorkout, arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        let day = app.buttons[AccessibilityID.routine("DIA1")]
        XCTAssertTrue(day.appears(timeout: 20))
        day.tap()
        let title = app.header("Día 1")
        XCTAssertTrue(title.appears(timeout: 10))
        let place = day.frame
        let cloud = app.buttons[AccessibilityID.syncIndicator].firstMatch.frame
        XCTAssertEqual(place.midY, cloud.midY, accuracy: 1, "A la altura de la nube")
        XCTAssertEqual(place.minX, title.frame.minX, accuracy: 1, "En el margen, encima del nombre")
        let last = app.buttons[AccessibilityID.routine("DIA3")]
        XCTAssertTrue(last.isHittable)
        XCTAssertLessThan(last.frame.maxX, cloud.minX, "Los tres caben al lado de la nube")

        let titleTop = title.frame.minY
        app.swipeUp()
        XCTAssertLessThan(title.frame.minY, titleTop, "La pantalla no se ha desplazado")
        XCTAssertEqual(day.frame, place, "Los días no se mueven")
        last.tap()
        XCTAssertTrue(app.header("Día 3").appears(timeout: 5))
        XCTAssertTrue(last.isSelected)
    }

    /// Tocar la pestaña con el entreno en curso vuelve a Entrenar sin terminarlo, y «Seguir» lleva a él
    /// aunque se esté mirando otro día.
    @MainActor
    func testTocarLaPestanaSaleDelEntrenoYSeguirVuelve() {
        let app = XCUIApplication.launchDemo(screen: WorkoutDemoScreen.workout)
        let finish = app.buttons[AccessibilityID.finishWorkout]
        XCTAssertTrue(finish.appears(timeout: 20))
        app.tabBars.buttons["Entrenar"].tap()
        let resume = app.buttons[AccessibilityID.resumeWorkout]
        XCTAssertTrue(resume.appears(timeout: 10), "El entreno sigue en curso")
        XCTAssertEqual(resume.label, "Seguir con el entreno")
        XCTAssertTrue(finish.waitForNonExistence(timeout: 10))

        app.buttons[AccessibilityID.routine("DIA3")].tap()
        XCTAssertTrue(app.header("Día 3").appears(timeout: 10))
        resume.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.card("jalon_al_pecho")].firstMatch.appears(timeout: 10), "Sigue el del Día 1")
    }
}
