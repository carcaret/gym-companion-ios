import XCTest

/// Las piezas del rediseño (#130) en su pantalla de muestra, en los tres días y sin día: con los dos
/// aspectos y con letra normal y grande, sin más cambio entre unas y otras que los argumentos.
final class ComponentsScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSobrio() { captureComponents(look: LaunchArgument.Look.sobrio) }

    @MainActor
    func testSobrioConLetraGrande() { captureComponents(look: LaunchArgument.Look.sobrio, largeText: true) }

    @MainActor
    func testColorDelDia() { captureComponents(look: LaunchArgument.Look.colorDelDia) }

    @MainActor
    func testColorDelDiaConLetraGrande() { captureComponents(look: LaunchArgument.Look.colorDelDia, largeText: true) }

    @MainActor
    private func captureComponents(look: LaunchArgument.Look, largeText: Bool = false) {
        var arguments = [LaunchArgument.look.rawValue, look.rawValue]
        if largeText { arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"] }
        let app = XCUIApplication.launchDemo(.components, arguments: arguments)
        XCTAssertTrue(app.staticTexts[look.rawValue].appears(timeout: 20), "La muestra no ha salido con el aspecto \(look.rawValue)")
        let prefix = "90-piezas-\(look.rawValue)" + (largeText ? "-letra-grande" : "")
        for (index, day) in ["Día 1", "Día 2", "Día 3", "Sin día"].enumerated() {
            let chip = app.buttons[day]
            chip.tap()
            XCTAssertTrue(chip.isSelected, "No se ha elegido \(day)")
            capture(app, "\(prefix)-\(index + 1)")
        }
        // Lo que no cabe: el cuerpo entero por los dos lados, del color de un día.
        app.buttons["Día 1"].tap()
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.images["De espaldas"].isHittable, "No se ve el cuerpo de espaldas")
        capture(app, "\(prefix)-5-cuerpo")
    }
}
