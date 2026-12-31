import XCTest

// Los recorridos que repiten los tests de UI: arrancar, empezar el entreno, abrir una sesión, la ficha
// de un ejercicio desde Progreso y los ajustes.
extension XCUIApplication {
    /// La app arrancada con los datos de ejemplo (`-demo`) y lo que se pida además.
    @MainActor
    static func launchDemo(_ extra: LaunchArgument..., arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [LaunchArgument.demo.rawValue] + extra.map(\.rawValue) + arguments
        app.launch()
        return app
    }

    /// La demo, ya en una pantalla (`RoutinesDemoScreen.day1`…). `tab`, la pestaña en la que se empuja
    /// una compartida, y `look`, el aspecto.
    @MainActor
    static func launchDemo(screen: some RawRepresentable<String>, tab: String? = nil, look: LaunchArgument.Look = .sobrio) -> XCUIApplication {
        var arguments = [LaunchArgument.screen.rawValue, screen.rawValue, LaunchArgument.look.rawValue, look.rawValue]
        if let tab { arguments += [LaunchArgument.tab.rawValue, tab] }
        return launchDemo(arguments: arguments)
    }

    /// Entrenar → Día 1 → «Empezar», hasta que sale el entreno en curso.
    @MainActor
    func startWorkout(timeout: TimeInterval = 10) {
        tabBars.buttons["Entrenar"].tap()
        XCTAssertTrue(buttons[AccessibilityID.routine("DIA1")].appears(timeout: timeout))
        buttons[AccessibilityID.routine("DIA1")].tap()
        XCTAssertTrue(buttons[AccessibilityID.startWorkout].appears(timeout: 10))
        buttons[AccessibilityID.startWorkout].tap()
        XCTAssertTrue(buttons[AccessibilityID.finishWorkout].appears(timeout: 10))
    }

    /// «Finalizar entreno» y «Finalizar» en el globo que pregunta, hasta que se vuelve a Entrenar.
    @MainActor
    func finishWorkout() {
        buttons[AccessibilityID.finishWorkout].tap()
        let confirm = buttons["Finalizar"].firstMatch
        XCTAssertTrue(confirm.appears(timeout: 5), "Tiene que preguntar antes de finalizar")
        confirm.tap()
        XCTAssertTrue(buttons[AccessibilityID.routine("DIA1")].appears(timeout: 10), "Al finalizar se vuelve a Entrenar")
        // Al entreno aún le puede quedar un instante en pantalla: Entrenar ya se ve debajo mientras se va.
        XCTAssertTrue(buttons[AccessibilityID.finishWorkout].waitForNonExistence(timeout: 5), "El entreno sigue abierto")
    }

    /// La primera sesión del Historial (la más reciente).
    @MainActor
    var firstHistorySession: XCUIElement {
        buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityID.historyPrefix)).firstMatch
    }

    /// La pestaña Historial, bajada hasta sus sesiones: el calendario va encima y, según las semanas del
    /// mes, la primera puede quedar fuera de la pantalla (y entonces la lista no la crea).
    @MainActor
    func openHistory(timeout: TimeInterval = 20) {
        tabBars.buttons["Historial"].tap()
        showHistorySessions(timeout: timeout)
    }

    /// Baja despacio y aguantando antes de soltar, para que la lista no siga sola y deje atrás la
    /// primera, hasta que se ve entera por encima de la barra de pestañas y caben otras debajo.
    @MainActor
    func showHistorySessions(timeout: TimeInterval = 20) {
        XCTAssertTrue(staticTexts[AccessibilityID.calendarTitle].appears(timeout: timeout), "Falta el calendario")
        for _ in 0..<4 where !(firstHistorySession.exists && firstHistorySession.frame.maxY < frame.height * 0.6) {
            coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                       withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(firstHistorySession.appears(timeout: timeout), "No hay ninguna sesión")
    }

    /// Desplaza la pantalla hasta que el elemento queda entero encima de la barra de pestañas: Progreso no
    /// cabe de una vez, y lo que está debajo de la barra existe pero el toque se lo lleva ella. `floor`, lo que
    /// haya fijo encima de ella (el descanso, en el entreno).
    @MainActor
    func reveal(_ element: XCUIElement, above floor: XCUIElement? = nil) {
        XCTAssertTrue(element.appears(timeout: 20))
        let bar = floor ?? tabBars.firstMatch
        for _ in 0..<8 where element.frame.maxY > bar.frame.minY {
            coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)),
                       withVelocity: .default, thenHoldForDuration: 0.1)
        }
        XCTAssertLessThanOrEqual(element.frame.maxY, bar.frame.minY, "No se llega a \(element)")
    }

    /// Progreso → Todos los ejercicios, al final de la pantalla.
    @MainActor
    func openAllExercises() {
        let all = buttons[AccessibilityID.allExercises]
        reveal(all)
        all.tap()
        XCTAssertTrue(navigationBars["Todos los ejercicios"].appears(timeout: 10))
    }

    /// Progreso → Ejercicios → Press Banca, hasta que sale su ficha.
    @MainActor
    func openExerciseFromProgress() {
        let expand = buttons[AccessibilityID.statsExercises]
        reveal(expand)
        let row = buttons[AccessibilityID.statsRow("press_banca")]
        // Al volver a Progreso sigue desplegada.
        if !row.exists { expand.tap() }
        reveal(row)
        row.tap()
        XCTAssertTrue(header("Press Banca").appears(timeout: 20))
    }

    /// La cabecera de una pantalla con ese título (la barra no lo enseña).
    @MainActor
    func header(_ title: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "identifier == %@ AND label == %@", AccessibilityID.headerTitle, title)).firstMatch
    }

    /// Volver deslizando desde el borde izquierdo, hasta el final. `height`, a qué altura (de 0 a 1).
    @MainActor
    func swipeBack(at height: CGFloat = 0.5) {
        let edge = coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: height))
        edge.press(forDuration: 0.1, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: height)))
    }

    /// Abre los ajustes de sincronización como lo haría el usuario: el menú del indicador y, con
    /// `-demo` (sin GitHub), «Configurar GitHub…».
    @MainActor
    func openSyncSettings() {
        let indicator = buttons[AccessibilityID.syncIndicator].firstMatch
        XCTAssertTrue(indicator.appears(timeout: 20))
        indicator.tap()
        let configure = buttons["Configurar GitHub…"].firstMatch
        XCTAssertTrue(configure.appears(timeout: 10))
        configure.tap()
        XCTAssertTrue(navigationBars["Sincronización"].appears(timeout: 10), "No se abrió la hoja de los ajustes")
    }
}
