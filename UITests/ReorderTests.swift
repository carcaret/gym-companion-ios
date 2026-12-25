import XCTest

/// Ordenar el entreno manteniendo pulsada una tarjeta (2026-12-25): todas se encogen, la levantada
/// va al puesto que hay debajo del dedo y al soltar la abierta sigue abierta. Las cuentas y el
/// desplazamiento en los bordes, en `ReorderDragTests`.
final class ReorderTests: XCTestCase {
    /// Lo que mide una fila encogida con la letra normal (`ActiveWorkoutView.compactHeight`).
    private let rowHeight: CGFloat = 68

    override func setUp() {
        continueAfterFailure = false
    }

    /// Cogida por un botón de dentro, que no cuenta como tocado.
    @MainActor
    func testUnaTarjetaAbiertaBajaAlUltimoPuestoYSigueAbierta() {
        let (app, top) = startWorkout()
        card(app, "press_banca").tap()
        let plus = app.buttons[AccessibilityID.parameter(.weight, .plus)].firstMatch
        XCTAssertTrue(plus.appears(timeout: 5))
        let weight = app.textFields[AccessibilityID.parameter(.weight, .field)].firstMatch
        let before = weight.value as? String

        drag(plus, toSlot: 2, top: top)

        XCTAssertLessThan(card(app, "jalon_al_pecho").frame.minY, card(app, "press_banca").frame.minY)
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
        XCTAssertEqual(weight.value as? String, before)
        capture(app, "16-hoy-ordenado")
    }

    @MainActor
    func testUnaTarjetaDebajoDeLaAbiertaSubeAlPrimerPuesto() {
        let (app, top) = startWorkout()
        card(app, "press_banca").tap()

        drag(card(app, "curl_biceps"), toSlot: 0, top: top)

        XCTAssertLessThan(card(app, "curl_biceps").frame.minY, card(app, "press_banca").frame.minY)
        XCTAssertEqual(card(app, "curl_biceps").value as? String, "Plegado")
        XCTAssertEqual(card(app, "press_banca").value as? String, "Desplegado")
    }

    @MainActor
    func testMantenerPulsadoYSoltarSinMoverNoHaceNada() {
        let (app, _) = startWorkout()
        card(app, "curl_biceps").press(forDuration: 1.2)

        XCTAssertEqual(card(app, "curl_biceps").value as? String, "Plegado", "Soltar no cuenta como un toque")
        XCTAssertLessThan(card(app, "press_banca").frame.minY, card(app, "curl_biceps").frame.minY)
        XCTAssertLessThan(card(app, "curl_biceps").frame.minY, card(app, "jalon_al_pecho").frame.minY)

        card(app, "curl_biceps").tap()
        XCTAssertEqual(card(app, "curl_biceps").value as? String, "Desplegado", "Después, un toque la abre")
    }

    /// Con la letra más grande no caben ni encogidas: con el dedo quieto en el borde de abajo, la
    /// lista se desplaza hasta la última.
    @MainActor
    func testSiNoCabenSeDesplazaAlLlegarAlBorde() {
        let app = XCUIApplication.launchDemo(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.startWorkout()
        let first = card(app, "press_banca")
        XCTAssertTrue(first.appears(timeout: 10))
        let finger = first.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        let edge = app.buttons[AccessibilityID.addExercise].frame.minY - 15
        finger.press(forDuration: 0.9, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: edge - finger.screenPoint.y)), withVelocity: 200, thenHoldForDuration: 2)

        capture(app, "80-letra-grande-ordenado")
        let cards = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.cardPrefix))
        XCTAssertEqual(cards.element(boundBy: 0).identifier, AccessibilityID.card("curl_biceps"))
        XCTAssertEqual(cards.element(boundBy: 1).identifier, AccessibilityID.card("jalon_al_pecho"))
    }

    /// La app con el entreno empezado y dónde empieza la lista, con la primera tarjeta en su sitio.
    @MainActor
    private func startWorkout() -> (app: XCUIApplication, top: CGFloat) {
        let app = XCUIApplication.launchDemo()
        app.startWorkout()
        XCTAssertTrue(card(app, "press_banca").appears(timeout: 10))
        return (app, card(app, "press_banca").frame.midY - rowHeight / 2)
    }

    @MainActor
    private func card(_ app: XCUIApplication, _ exercise: String) -> XCUIElement {
        app.buttons[AccessibilityID.card(exercise)].firstMatch
    }

    /// Mantiene pulsado y arrastra hasta el centro del puesto `slot` de la lista encogida.
    @MainActor
    private func drag(_ element: XCUIElement, toSlot slot: Int, top: CGFloat) {
        let finger = element.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        let distance = top + (CGFloat(slot) + 0.5) * rowHeight - finger.screenPoint.y
        finger.press(forDuration: 0.9, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: 160, thenHoldForDuration: 0.5)
    }
}
