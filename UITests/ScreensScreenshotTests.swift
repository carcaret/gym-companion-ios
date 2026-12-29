import XCTest

/// Las pantallas del rediseño, abiertas directamente (`-pantalla`), con los dos aspectos: con «Color del
/// día» tiene que cambiar la app entera, también la hora y la batería sobre una cabecera de color. Cada
/// pantalla añade las suyas en su fichero (#134–#139).
final class ScreensScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSobrio() { captureScreens(look: .sobrio) }

    @MainActor
    func testColorDelDia() { captureScreens(look: .colorDelDia) }

    @MainActor
    private func captureScreens(look: LaunchArgument.Look) {
        capture(RoutinesDemoScreen.routines, look) { $0.buttons[AccessibilityID.routine("DIA1")] }
        capture(RoutinesDemoScreen.resume, look) { $0.buttons[AccessibilityID.resumeWorkout] }
        capture(RoutinesDemoScreen.day1, look) { $0.buttons[AccessibilityID.startWorkout] }
        capture(WorkoutDemoScreen.workout, look) { $0.buttons[AccessibilityID.finishWorkout] }
        capture(HistoryDemoScreen.history, look) { $0.staticTexts[AccessibilityID.calendarTitle] }
        capture(HistoryDemoScreen.session, look) { $0.buttons[AccessibilityID.sessionEdit] }
        capture(ProgressDemoScreen.progress, look) { $0.buttons[AccessibilityID.statsExercises] }
        capture(ProgressDemoScreen.group, look) { $0.header("Femoral y glúteo") }
        capture(ProgressDemoScreen.allExercises, look) { $0.buttons[AccessibilityID.allExercisesRow("press_banca")] }
        capture(ProgressDemoScreen.catalog, look) { $0.navigationBars["Ejercicios"] }
        capture(ExerciseDemoScreen.exercise, look) { $0.header("Press Banca") }
        capture(ExerciseDemoScreen.former, look) { $0.header("Press Militar") }
        capture(MonthDemoScreen.month, look) { $0.staticTexts["Resumen del mes"] }
    }

    /// `landmark`: lo que dice que la pantalla ya está.
    @MainActor
    private func capture(_ screen: some RawRepresentable<String>, _ look: LaunchArgument.Look, landmark: (XCUIApplication) -> XCUIElement) {
        let app = XCUIApplication.launchDemo(screen: screen, look: look)
        XCTAssertTrue(landmark(app).appears(timeout: 20), "No se ha abierto «\(screen.rawValue)»")
        capture(app, "95-\(look.rawValue)-\(screen.rawValue)")
    }
}
