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
