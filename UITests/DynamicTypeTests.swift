import XCTest

/// La letra sigue el tamaño de texto del iPhone (Dynamic Type): con letra grande, las filas y las tarjetas
/// crecen para que quepa. Con el tamaño normal todo mide lo que en la PWA.
final class DynamicTypeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Con un solo arranque, con letra grande: abrir, cerrar y volver a abrir la app para medirla
    /// también con letra normal fallaba a veces al relanzar en el simulador (2026-10-26). La
    /// fila de un ejercicio mide 64 pt con la letra normal y unos 80 con esta.
    @MainActor
    func testLaLetraGrandeAgrandaLasTarjetas() {
        let app = XCUIApplication.launchDemo(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        app.tabBars.buttons["Entrenar"].tap()
        let day = app.buttons[AccessibilityID.routine("DIA1")]
        XCTAssertTrue(day.appears(timeout: 20))
        day.tap()
        let row = app.buttons[AccessibilityID.plannedExercise("press_banca")]
        XCTAssertTrue(row.appears(timeout: 10))
        XCTAssertGreaterThan(row.frame.height, 70, "Con letra grande la fila de un ejercicio tiene que crecer")
        capture(app, "80-letra-grande-entrenar")

        app.buttons[AccessibilityID.startWorkout].tap()
        let exercise = app.buttons[AccessibilityID.card("press_banca")].firstMatch
        XCTAssertTrue(exercise.appears(timeout: 20))
        exercise.tap()
        capture(app, "80-letra-grande-entreno")
    }
}
