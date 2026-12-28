import XCTest

/// El resumen del mes (#139): se pasa de mes con las flechas, y VoiceOver lee frases enteras.
final class MonthSummaryTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testPasarDeMes() {
        let app = XCUIApplication.launchDemo(screen: MonthDemoScreen.full)
        let title = app.staticTexts[AccessibilityID.headerTitle]
        XCTAssertTrue(title.appears(timeout: 20))
        let month = title.label

        let previous = app.buttons[AccessibilityID.monthPrevious]
        let next = app.buttons[AccessibilityID.monthNext]
        XCTAssertEqual(previous.label, "Mes anterior")
        XCTAssertEqual(next.label, "Mes siguiente")
        XCTAssertGreaterThanOrEqual(next.frame.width, minimumTouchTarget)
        XCTAssertLessThanOrEqual(previous.frame.maxX, next.frame.minX + 0.5, "Las dos flechas no se montan")

        previous.tap()
        XCTAssertTrue(waitForChange(of: title, from: month), "La flecha pasa al mes anterior")
        let earlier = title.label
        next.tap()
        XCTAssertTrue(waitForChange(of: title, from: earlier))
        XCTAssertEqual(title.label, month, "Y la otra vuelve")
    }

    @MainActor
    func testVoiceOverLeeFrasesEnteras() {
        let app = XCUIApplication.launchDemo(screen: MonthDemoScreen.full)
        // El Peso Muerto de la demo sube cada tres semanas: en un mes entero, siempre.
        let increase = app.descendants(matching: .any)[AccessibilityID.monthIncrease("peso_muerto")].firstMatch
        XCTAssertTrue(increase.appears(timeout: 20))
        XCTAssertTrue(increase.label.hasPrefix("Peso Muerto, de ") && increase.label.hasSuffix(" kilos"), increase.label)
        let body = app.descendants(matching: .any)[AccessibilityID.monthBody].firstMatch
        XCTAssertTrue(body.label.hasPrefix("Más trabajo: "), body.label)
    }

    @MainActor
    private func waitForChange(of element: XCUIElement, from label: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", label), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 10) == .completed
    }
}
