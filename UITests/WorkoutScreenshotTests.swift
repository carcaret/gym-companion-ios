import XCTest

/// El entreno en curso (#135): de 3 a 6 series, con un nombre largo, saltado, descansando y cumplido, y con
/// letra grande.
final class WorkoutScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testEntreno() {
        let screens: [WorkoutDemoScreen] = [.open, .sixSeries, .skipped, .resting, .overdue]
        for screen in screens {
            capture(XCUIApplication.launchDemo(screen: screen), screen, "")
        }
    }

    @MainActor
    func testLetraGrande() {
        let app = XCUIApplication.launchDemo(arguments: [
            LaunchArgument.screen.rawValue, WorkoutDemoScreen.overdue.rawValue,
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM",
        ])
        capture(app, .overdue, "-letra-grande")
    }

    @MainActor
    private func capture(_ app: XCUIApplication, _ screen: WorkoutDemoScreen, _ suffix: String) {
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.series(0)].firstMatch.appears(timeout: 20), "No se ha abierto «\(screen.rawValue)»")
        capture(app, "96-\(screen.rawValue)\(suffix)")
    }
}
