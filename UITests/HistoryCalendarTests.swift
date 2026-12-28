import XCTest

/// El calendario del Historial (#136) con el dedo: lo que no ven los tests del modelo es que deslizar de
/// mes convive con desplazar la lista y con los días, que son botones.
final class HistoryCalendarTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testPasarDeMesYAbrirUnDia() {
        let app = XCUIApplication.launchDemo(screen: HistoryDemoScreen.history)
        let title = app.staticTexts[AccessibilityID.calendarTitle]
        XCTAssertTrue(title.appears(timeout: 20))
        let current = title.label
        XCTAssertFalse(app.buttons[AccessibilityID.calendarNext].isEnabled, "El de hoy es el último")

        swipeCalendar(app, from: 0.25, to: 0.8)
        expectTitle(app, not: current)
        let previous = title.label
        swipeCalendar(app, from: 0.8, to: 0.25)
        expectTitle(app, not: previous)
        XCTAssertEqual(title.label, current, "Deslizar al otro lado vuelve")
        app.buttons[AccessibilityID.calendarPrevious].tap()
        expectTitle(app, not: current)
        XCTAssertEqual(title.label, previous, "La flecha y deslizar llevan al mismo mes")

        // El mes pasado siempre tiene entrenos en la demo. VoiceOver: «14 de diciembre, Día 1».
        let day = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.calendarDayPrefix)).firstMatch
        XCTAssertTrue(day.appears(timeout: 5))
        XCTAssertNotNil(day.label.range(of: #"^\d+ de [a-z]+, Día \d$"#, options: .regularExpression), day.label)
        XCTAssertGreaterThanOrEqual(day.frame.width, minimumTouchTarget)
        XCTAssertGreaterThanOrEqual(day.frame.height, minimumTouchTarget)
        day.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.sessionEdit].appears(timeout: 10), "Tocar un día abre su sesión")
        app.swipeBack()
        XCTAssertTrue(title.appears(timeout: 10))
        XCTAssertEqual(title.label, previous, "Al volver, el calendario sigue en su mes")
    }

    /// En el año se tocan los meses, no las celdas.
    @MainActor
    func testDelAnoAUnMes() {
        let app = XCUIApplication.launchDemo(screen: HistoryDemoScreen.year)
        let title = app.staticTexts[AccessibilityID.calendarTitle]
        XCTAssertTrue(title.appears(timeout: 20))
        let year = title.label
        let months = (1...12).map { app.buttons[AccessibilityID.calendarMonth($0)] }
        XCTAssertTrue(months[0].appears(timeout: 10))
        guard let month = months.first(where: \.isEnabled) else { return XCTFail("Ningún mes se puede tocar") }
        XCTAssertGreaterThanOrEqual(month.frame.width, minimumTouchTarget)
        XCTAssertGreaterThanOrEqual(month.frame.height, minimumTouchTarget)
        month.tap()
        expectTitle(app, not: year)
        XCTAssertTrue(title.label.hasSuffix(" de \(year)"), title.label)
    }

    /// De lado a lado, por encima de los días.
    @MainActor
    private func swipeCalendar(_ app: XCUIApplication, from start: CGFloat, to end: CGFloat) {
        let title = app.staticTexts[AccessibilityID.calendarTitle].frame
        let y = title.midY + 110
        let origin = app.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: app.frame.width * start, dy: y))
            .press(forDuration: 0, thenDragTo: origin.withOffset(CGVector(dx: app.frame.width * end, dy: y)),
                   withVelocity: .fast, thenHoldForDuration: 0)
    }

    @MainActor
    private func expectTitle(_ app: XCUIApplication, not previous: String) {
        let changed = expectation(for: NSPredicate(format: "label != %@", previous), evaluatedWith: app.staticTexts[AccessibilityID.calendarTitle])
        wait(for: [changed], timeout: 10)
    }
}
