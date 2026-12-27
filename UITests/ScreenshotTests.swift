import XCTest

/// Recorre las pantallas principales y guarda una captura de cada una en el resultado de los
/// tests; el CI las publica como artefacto "capturas" (ver CLAUDE.md).
final class ScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Cada pestaña se abre y enseña su título. Sin datos: Entrenar dice qué hacer con la rutina vacía.
    @MainActor
    func testPestanas() {
        let app = XCUIApplication()
        app.launch()
        // Pestaña, el título de su pantalla y nombre de la captura.
        let tabs = [("Entrenar", app.header("Día 1"), "01-entrenar"), ("Historial", app.navigationBars["Historial"], "02-historial"),
                    ("Progreso", app.navigationBars["Progreso"], "03-progreso")]
        for (tab, title, name) in tabs {
            app.tabBars.buttons[tab].tap()
            XCTAssertTrue(title.appears(timeout: 10), "No se abrió \(tab)")
            capture(app, name)
        }
        XCTAssertTrue(app.buttons[AccessibilityID.syncIndicator].exists)
    }

    /// Hoy con datos de ejemplo (`-demo`): lo que toca, entreno, tarjeta abierta y entreno
    /// terminado. Los tres días, en `TodayScreenshotTests`.
    @MainActor
    func testHoy() {
        // El bocadillo de la tira, 10 s: con la máquina cargada, a los 3 s ya no salía en la captura.
        let app = XCUIApplication.launchDemo(.longBubbles)
        app.tabBars.buttons["Entrenar"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.routine("DIA1")].appears(timeout: 10))
        capture(app, "10-hoy-entrenar")

        app.buttons[AccessibilityID.routine("DIA1")].tap()
        XCTAssertTrue(app.header("Día 1").appears(timeout: 10))
        app.buttons[AccessibilityID.startWorkout].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.finishWorkout].appears(timeout: 10))
        capture(app, "12-hoy-entreno")

        app.buttons[AccessibilityID.card("press_banca")].firstMatch.tap()
        capture(app, "13-hoy-tarjeta")

        // Un toque en la penúltima barra de «Últimas sesiones»: su bocadillo.
        let bars = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.stripBarPrefix))
        XCTAssertTrue(bars.firstMatch.appears(timeout: 10))
        bars.element(boundBy: bars.count - 2).tap()
        capture(app, "15-hoy-tira-bocadillo")

        app.buttons[AccessibilityID.finishWorkout].tap()
        let confirmFinish = app.buttons["Finalizar"].firstMatch
        XCTAssertTrue(confirmFinish.appears(timeout: 5))
        capture(app, "14-hoy-finalizar")
        confirmFinish.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.routine("DIA1")].appears(timeout: 10))

        app.tabBars.buttons["Historial"].tap()
        let first = app.firstHistorySession
        XCTAssertTrue(first.appears(timeout: 10))
        capture(app, "20-historial-lista")

        first.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.card("press_banca")].firstMatch.appears(timeout: 10))
        app.buttons[AccessibilityID.card("press_banca")].firstMatch.tap()
        // Con la tarjeta ya abierta del todo: sin esperar, la captura salía a medio abrir.
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.series(0)].firstMatch.appears(timeout: 10))
        capture(app, "21-historial-detalle")

        app.buttons[AccessibilityID.sessionEdit].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.sessionDone].appears(timeout: 10))
        XCTAssertTrue(app.buttons[AccessibilityID.parameter(.weight, .plus)].firstMatch.appears(timeout: 10))
        capture(app, "22-historial-editando")
        // Sin cambios, la ✕ cierra la hoja sin preguntar.
        app.buttons[AccessibilityID.sessionCancel].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.sessionEdit].appears(timeout: 10))

        app.tabBars.buttons["Progreso"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.statsExercises].appears(timeout: 10))
        capture(app, "40-progreso")  // plegada: solo los estancados
        app.buttons[AccessibilityID.statsExercises].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.statsRow("press_banca")].appears(timeout: 10))
        capture(app, "42-progreso-todos")

        app.buttons[AccessibilityID.statsRow("press_banca")].tap()
        XCTAssertTrue(app.buttons["Ver en Gráficas"].firstMatch.appears(timeout: 10))
        capture(app, "43-progreso-ejercicio")  // sus últimas sesiones
        app.buttons["Ver en Gráficas"].firstMatch.tap()
        XCTAssertTrue(app.header("Press Banca").appears(timeout: 10))
        capture(app, "41-progreso-ficha")
        app.tabBars.buttons["Progreso"].tap()  // tocar otra vez la pestaña vuelve a Progreso
        XCTAssertTrue(app.navigationBars["Progreso"].appears(timeout: 10))

        // El catálogo, en la barra de Progreso.
        app.buttons[AccessibilityID.catalogButton].tap()
        XCTAssertTrue(app.navigationBars["Ejercicios"].appears(timeout: 10))
        capture(app, "50-catalogo")

        // Los ajustes, desde la nube de la pantalla de entrada de Entrenar.
        app.tabBars.buttons["Entrenar"].tap()
        app.openSyncSettings()
        XCTAssertTrue(app.staticTexts[AccessibilityID.settingsVersion].appears(timeout: 10))
        capture(app, "60-ajustes")
    }
}
