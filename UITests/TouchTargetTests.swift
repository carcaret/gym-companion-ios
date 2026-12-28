import XCTest

/// Los 44 pt que pide Apple. Con los decimales, pueden salir como 43,99999999999999.
let minimumTouchTarget: CGFloat = 44 - 0.001

/// Las zonas de toque miden al menos 44 × 44 pt, como pide Apple (repaso de la HIG, 2026-10-28):
/// en mitad del entreno, con el dedo sudado, es donde más se falla. Crecen sin montarse unas con
/// otras (condición del usuario) y sin cambiar lo que se ve.
final class TouchTargetTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLosControlesDeLaTarjetaMiden44YNoSeMontan() {
        let app = XCUIApplication.launchDemo()
        app.startWorkout()
        let header = app.buttons[AccessibilityID.card("press_banca")].firstMatch
        XCTAssertTrue(header.appears(timeout: 10))
        if header.value as? String == "Plegado" { header.tap() }
        let firstSeries = app.descendants(matching: .any)[AccessibilityID.series(0)].firstMatch
        XCTAssertTrue(firstSeries.appears(timeout: 5))

        var targets: [(String, CGRect)] = [("cabecera", header.frame)]
        for name in [AccessibilityID.parameter(.weight, .field), AccessibilityID.parameter(.weight, .minus), AccessibilityID.parameter(.weight, .plus),
                     AccessibilityID.finishWorkout, AccessibilityID.workoutRest] {
            targets.append((name, app.buttons[name].firstMatch.frame))
        }
        let series = app.descendants(matching: .any).matching(NSPredicate(format: "identifier MATCHES 'series-[0-9]+'"))
        XCTAssertEqual(series.count, 3)
        for index in 0..<series.count {
            targets.append(("series-\(index)", series.element(boundBy: index).frame))
        }

        for (name, frame) in targets {
            XCTAssertGreaterThanOrEqual(frame.height, minimumTouchTarget, "\(name) mide \(frame.height) pt de alto")
            XCTAssertGreaterThanOrEqual(frame.width, minimumTouchTarget, "\(name) mide \(frame.width) pt de ancho")
        }
        for (i, (name, frame)) in targets.enumerated() {
            for (other, otherFrame) in targets[(i + 1)...] {
                let overlap = frame.intersection(otherFrame)
                XCTAssertFalse(!overlap.isNull && overlap.width > 0.5 && overlap.height > 0.5, "\(name) se monta con \(other)")
            }
        }

        // El peso se toca en todo el ancho, no solo en el número.
        let weight = app.buttons[AccessibilityID.parameter(.weight, .field)].firstMatch
        weight.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.appears(timeout: 5), "Tocar a un lado del peso no abre el teclado")
    }

    /// En Progreso se toca toda la fila, no solo la línea de texto: la cabecera de «Ejercicios»,
    /// cada ejercicio, «Ver en Gráficas» y cada grupo muscular.
    @MainActor
    func testLasFilasDeProgresoSeTocanEnteras() {
        let app = XCUIApplication.launchDemo()
        app.tabBars.buttons["Progreso"].tap()
        let expand = app.buttons[AccessibilityID.statsExercises]
        XCTAssertTrue(expand.appears(timeout: 20))
        expand.tap()
        let row = app.buttons[AccessibilityID.statsRow("press_banca")]
        XCTAssertTrue(row.appears(timeout: 10))
        row.tap()
        let open = app.buttons["Ver en Gráficas"].firstMatch
        XCTAssertTrue(open.appears(timeout: 10))
        let group = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.statsGroupPrefix)).firstMatch
        XCTAssertTrue(group.appears(timeout: 10))

        // Las secciones van a 16 pt de cada borde: la fila entera mide el ancho de la pantalla
        // menos 32.
        let sectionWidth = app.windows.firstMatch.frame.width - 32
        for (name, element) in [("Ejercicios", expand), ("el ejercicio", row), ("Ver en Gráficas", open), ("el grupo", group)] {
            XCTAssertGreaterThanOrEqual(element.frame.width, sectionWidth - 1, "\(name) solo se toca en \(element.frame.width) pt")
            XCTAssertGreaterThanOrEqual(element.frame.height, minimumTouchTarget, "\(name) mide \(element.frame.height) pt de alto")
        }
    }
}
