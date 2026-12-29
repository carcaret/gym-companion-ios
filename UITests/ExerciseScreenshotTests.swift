import XCTest

/// Las capturas de la ficha de un ejercicio (#138). La de tres meses y la de uno antiguo, con los dos
/// aspectos, están también en `ScreensScreenshotTests`.
final class ExerciseScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Dos años en una sola gráfica, con una sesión elegida y, debajo, la lista.
    @MainActor
    func testMuchaHistoria() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.long)
        let weight = app.buttons[AccessibilityID.exerciseMeasure("weight")]
        XCTAssertTrue(weight.appears(timeout: 20))
        capture(app, "44-ficha-larga-ultimas")
        weight.tap()
        let chart = app.descendants(matching: .any)[AccessibilityID.exerciseChart].firstMatch
        XCTAssertTrue(chart.appears(timeout: 20))
        // Al entrar, la última: su fecha queda en el borde.
        capture(app, "44-ficha-larga-peso")
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        capture(app, "44-ficha-larga")
        app.buttons[AccessibilityID.exerciseMeasure("e1RM")].tap()
        capture(app, "44-ficha-larga-e1rm")
        app.swipeUp()
        capture(app, "44-ficha-larga-sesiones")
    }

    @MainActor
    func testLeFaltanReps() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.short)
        XCTAssertTrue(app.staticTexts[AccessibilityID.exerciseShownTitle].appears(timeout: 20))
        capture(app, "43-ficha-le-faltan-reps")
    }

    @MainActor
    func testUnaSesion() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.single)
        XCTAssertTrue(app.header("Dominadas").appears(timeout: 20))
        capture(app, "45-ficha-una-sesion")
    }

    @MainActor
    func testSinSesiones() {
        let app = XCUIApplication.launchDemo(screen: ExerciseDemoScreen.never)
        XCTAssertTrue(app.staticTexts["Aún no lo has hecho"].appears(timeout: 20))
        capture(app, "46-ficha-sin-sesiones")
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: [
            LaunchArgument.screen.rawValue, ExerciseDemoScreen.exercise.rawValue,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
        ])
        XCTAssertTrue(app.header("Press Banca").appears(timeout: 20))
        capture(app, "47-ficha-letra-grande")
        app.reveal(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.exerciseSessionPrefix)).element(boundBy: 1))
        capture(app, "47-ficha-letra-grande-sesiones")
    }
}
