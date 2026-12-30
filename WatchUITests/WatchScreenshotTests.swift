import XCTest

/// La app de entreno del reloj (Series 10 de 46 mm) con datos de ejemplo y un entreno de mentira, y
/// sus capturas; el CI las publica en el artefacto "capturas" junto a las del iPhone (ver CLAUDE.md).
final class WatchScreenshotTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// El entreno midiéndose: el tiempo y el primer ejercicio; deslizando, el segundo; el
    /// descanso, que un toque empieza y otro para; la música, los controles y el resumen.
    @MainActor
    func testEntreno() {
        let app = XCUIApplication()
        app.launchArguments = [LaunchArgument.demo.rawValue]
        app.launch()
        XCTAssertTrue(app.staticTexts["Press Banca"].appears(timeout: 20))
        XCTAssertTrue(app.staticTexts["toca para descansar"].exists)
        // Pasados 10 minutos (la demo va por 23:41), nada se monta: el pulso, en la fila de la
        // hora, queda encima del tiempo, y el tiempo no pisa su texto.
        let heartRate = app.descendants(matching: .any)[AccessibilityID.watchHeartRate].firstMatch
        let elapsed = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+:[0-9]{2}$")).firstMatch
        let restLabel = app.staticTexts["toca para descansar"]
        XCTAssertTrue(heartRate.exists)
        XCTAssertLessThanOrEqual(heartRate.frame.maxY, elapsed.frame.minY, "pulso \(heartRate.frame), tiempo \(elapsed.frame)")
        XCTAssertFalse(elapsed.frame.intersects(restLabel.frame), "tiempo \(elapsed.frame), texto \(restLabel.frame)")
        XCTAssertLessThanOrEqual(restLabel.frame.maxX, app.windows.firstMatch.frame.maxX, "el texto se sale: \(restLabel.frame)")
        capture(app, "70-reloj-entreno")

        // Los ejercicios son páginas de un `ScrollView`: todos están en la jerarquía y, recortados,
        // siguen siendo «hittable», así que se mira cuál cae dentro de la lista.
        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let first = app.staticTexts["Press Banca"], second = app.staticTexts["Curl Bíceps"]
        func frames() -> String { "lista \(exercises.frame), primero \(first.frame), segundo \(second.frame)" }
        XCTAssertTrue(first.isShown(in: exercises), frames())
        // La lista llega hasta abajo: antes se cortaba unos 30 pt por encima de los puntos de las
        // páginas y «Última» no cabía (foto del reloj, 2026-10-30).
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(exercises.frame.maxY, screen.maxY - 12, "la lista no llega abajo: \(frames()), pantalla \(screen)")
        XCTAssertFalse(second.isShown(in: exercises), "se ve más de un ejercicio a la vez: \(frames())")
        exercises.swipeUp()
        XCTAssertTrue(second.becomesShown(in: exercises, timeout: 5), frames())
        XCTAssertFalse(first.isShown(in: exercises), "se ve más de un ejercicio a la vez: \(frames())")
        capture(app, "71-reloj-siguiente")

        let rest = app.buttons[AccessibilityID.watchRest]
        rest.tap()
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.watchWorkoutTime].firstMatch.exists, "no se ve el tiempo del entreno")
        capture(app, "72-reloj-descanso")
        rest.tap()
        XCTAssertTrue(app.staticTexts["toca para descansar"].appears(timeout: 5))

        // Como en Entreno: a la derecha, la música; a la izquierda, los controles.
        app.swipeLeft()
        capture(app, "73-reloj-musica")
        app.swipeRight()
        XCTAssertTrue(rest.appears(timeout: 5))

        app.swipeRight()
        let finish = app.buttons[AccessibilityID.watchFinish]
        XCTAssertTrue(finish.appears(timeout: 5))
        assertCentered(finish, in: app)
        XCTAssertLessThanOrEqual(finish.frame.maxY, screen.maxY - 12, "«Terminar» no cabe: \(finish.frame), pantalla \(screen)")
        capture(app, "74-reloj-controles")

        // Pregunta antes de terminar (decisión del usuario, 2026-10-31).
        finish.tap()
        XCTAssertTrue(app.staticTexts["¿Terminar el entreno?"].appears(timeout: 5), "Tiene que preguntar antes de terminar")
        let confirm = app.buttons[AccessibilityID.watchConfirmFinish], keep = app.buttons[AccessibilityID.watchKeepTraining]
        assertCentered(confirm, in: app)
        XCTAssertLessThanOrEqual(keep.frame.maxY, screen.maxY, "«Seguir» no cabe: \(keep.frame), pantalla \(screen)")
        capture(app, "75-reloj-terminar")
        keep.tap()
        XCTAssertTrue(finish.appears(timeout: 5), "«Seguir» tiene que volver a la página")
        finish.tap()
        XCTAssertTrue(confirm.appears(timeout: 5))
        confirm.tap()
        // El resumen entero se toca para cerrarlo; sin desplazar, con los récords.
        let done = app.buttons[AccessibilityID.watchDone]
        XCTAssertTrue(done.appears(timeout: 10))
        assertCentered(done, in: app)
        for text in ["Entreno terminado", "412 kcal · 118 ppm", "3 récords"] {
            XCTAssertTrue(done.label.contains(text), "Falta «\(text)» en el resumen: \(done.label)")
        }
        capture(app, "76-reloj-resumen")

        // En la demo no hay iPhone que lo termine: el entreno sigue ahí y se puede volver a empezar.
        done.tap()
        let start = app.buttons[AccessibilityID.watchStart]
        XCTAssertTrue(start.appears(timeout: 5))
        assertCentered(start, in: app)
        capture(app, "77-reloj-empezar")
    }

    /// Los botones a lo ancho van centrados, como los de las alertas del sistema: watchOS no los
    /// deja pasar de 178 pt y, alineados a la izquierda, sobraba un hueco a la derecha (2026-10-31).
    private func assertCentered(_ button: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(button.frame.midX, screen.midX, accuracy: 2,
                       "«\(button.label)» no está centrado: \(button.frame), pantalla \(screen)", file: file, line: line)
    }

    /// Sin entreno en curso, empezarlo en el reloj (2026-11-03): las rutinas; al tocar una, su
    /// pantalla con «Empezar», que vuelve con la flecha; y «Empezar» mide en seguida.
    @MainActor
    func testSinEntreno() {
        let app = XCUIApplication()
        app.launchArguments = [LaunchArgument.demoWithoutWorkout.rawValue]
        app.launch()
        let dayTwo = app.buttons[AccessibilityID.watchRoutine("DIA2")]
        XCTAssertTrue(dayTwo.appears(timeout: 20))
        XCTAssertTrue(app.buttons[AccessibilityID.watchRoutine("DIA1")].exists)
        capture(app, "78-reloj-rutinas")

        dayTwo.tap()
        let start = app.buttons[AccessibilityID.watchStart]
        XCTAssertTrue(start.appears(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 ejercicios"].exists)
        assertCentered(start, in: app)
        // Sin desplazar: los nombres de los ejercicios no están, para que «Empezar» quepa (2026-12-02).
        XCTAssertLessThanOrEqual(start.frame.maxY, app.windows.firstMatch.frame.maxY,
                                 "«Empezar» no cabe en la pantalla: \(start.frame)")
        capture(app, "79-reloj-empezar-rutina")

        start.tap()
        XCTAssertTrue(app.staticTexts["Sentadilla"].appears(timeout: 10))
        XCTAssertTrue(app.staticTexts["toca para descansar"].exists)
    }

    // MARK: - El rediseño (#132)

    @MainActor
    private func launchDemo(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [LaunchArgument.demo.rawValue] + arguments
        app.launch()
        return app
    }

    /// Tocar la tarjeta abre la lista; tocar uno salta a él y la cierra. Y con el nombre de dos
    /// líneas, 5 o 6 series y «Última», todo cabe en la pantalla.
    @MainActor
    func testListaDeEjercicios() {
        let app = launchDemo()
        let first = app.staticTexts["Press Banca"]
        XCTAssertTrue(first.appears(timeout: 20))
        // La tarjeta, a todo el ancho: la etiqueta del botón junta sus partes y empieza por el nombre.
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Press Banca'")).firstMatch
        XCTAssertTrue(card.exists)
        assertCentered(card, in: app)
        XCTAssertGreaterThan(card.frame.width, 178, "La tarjeta no llega a los lados: \(card.frame)")
        first.tap()
        let third = app.buttons[AccessibilityID.watchExerciseRow(2)]
        XCTAssertTrue(app.buttons[AccessibilityID.watchExerciseRow(0)].appears(timeout: 5), "No se abre la lista")
        capture(app, "80-reloj-lista")
        for _ in 0..<4 where !(third.exists && third.isHittable) { app.swipeUp() }
        XCTAssertTrue(third.appears(timeout: 5), "La lista no enseña el tercer ejercicio")
        third.tap()

        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let picked = app.staticTexts["Jalón al pecho"].firstMatch
        XCTAssertTrue(picked.becomesShown(in: exercises, timeout: 5), "No salta al ejercicio: \(picked.frame), lista \(exercises.frame)")
        capture(app, "81-reloj-cuatro-series")
        exercises.swipeUp()
        XCTAssertTrue(app.staticTexts["Press Inclinado en Máquina"].firstMatch.becomesShown(in: exercises, timeout: 5))
        let screen = app.windows.firstMatch.frame
        let last = app.staticTexts["Última"].firstMatch
        XCTAssertTrue(last.exists)
        XCTAssertLessThanOrEqual(last.frame.maxY, screen.maxY - 12, "«Última» no cabe: \(last.frame), pantalla \(screen)")
        capture(app, "82-reloj-dos-lineas")
        exercises.swipeUp()
        XCTAssertTrue(app.staticTexts["Saltado"].firstMatch.becomesShown(in: exercises, timeout: 5))
        capture(app, "83-reloj-saltado")
    }

    /// Durante la serie, la corona no hace nada (se giraba sin querer; decisión del usuario, 2026-12-30): ni
    /// cambia de ejercicio ni de página. Con el dedo, arriba y abajo pasan de ejercicio sin abrir la lista, y a
    /// los lados, también encima de la tarjeta, de página. Descansando, la corona sigue mirando otro.
    @MainActor
    func testPrioritario() { probe("prioritario") }
    @MainActor
    func testSimultaneo() { probe("simultaneo") }
    @MainActor
    func testNormal() { probe("normal") }

    @MainActor
    private func probe(_ variant: String) {
        continueAfterFailure = true
        let app = launchDemo(LaunchArgument.watchSwipe.rawValue, variant)
        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let first = app.staticTexts["Press Banca"], second = app.staticTexts["Curl Bíceps"]
        let rest = app.buttons[AccessibilityID.watchRest]
        XCTAssertTrue(first.appears(timeout: 20))
        for delta in [1.0, -1.0] {
            XCUIDevice.shared.rotateDigitalCrown(delta: delta)
            XCTAssertFalse(second.becomesShown(in: exercises, timeout: 2), "La corona cambia de ejercicio")
            XCTAssertTrue(first.isShown(in: exercises))
            XCTAssertTrue(rest.isHittable, "La corona cambia de página")
        }

        let list = app.buttons[AccessibilityID.watchExerciseRow(0)]
        exercises.swipeUp()
        XCTAssertTrue(second.becomesShown(in: exercises, timeout: 5), "Deslizar no pasa al siguiente")
        XCTAssertFalse(list.exists, "Deslizar abre la lista")
        exercises.swipeDown()
        XCTAssertTrue(first.becomesShown(in: exercises, timeout: 5), "Deslizar no vuelve al anterior")
        XCTAssertFalse(list.exists, "Deslizar abre la lista")

        exercises.swipeRight()
        XCTAssertTrue(app.buttons[AccessibilityID.watchFinish].appears(timeout: 5), "Deslizar a un lado no cambia de página")
        app.swipeLeft()
        XCTAssertTrue(rest.appears(timeout: 5))
    }

    /// Descansando, la corona sí mueve los ejercicios, también después de haber estado bloqueada en la serie.
    @MainActor
    func testCoronaDescansando() {
        let app = launchDemo(LaunchArgument.watchRest.rawValue, "30")
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 20))
        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let mine = app.staticTexts["Press Banca"]
        XCTAssertTrue(mine.isShown(in: exercises))
        XCUIDevice.shared.rotateDigitalCrown(delta: 1)
        let deadline = Date().addingTimeInterval(5)
        while mine.isShown(in: exercises), Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertFalse(mine.isShown(in: exercises), "La corona no mira otro ejercicio descansando")
    }

    /// "Serie 2, 10 repeticiones" → 10.
    private func reps(_ label: String) -> Int {
        label.split(whereSeparator: { !$0.isNumber }).last.flatMap { Int($0) } ?? -1
    }

    /// Tocar una casilla abre el dial de su serie (#156); la corona cambia las reps, la flecha pasa de serie
    /// y ✓ las guarda. El resto de la tarjeta sigue abriendo la lista (`testListaDeEjercicios`).
    @MainActor
    func testCambiarReps() {
        let app = launchDemo()
        let second = app.buttons[AccessibilityID.watchSeries(1, exercise: 0)]
        XCTAssertTrue(second.appears(timeout: 20))
        XCTAssertGreaterThan(second.frame.height, 36, "Casilla difícil de acertar: \(second.frame)")
        let before = second.label
        second.tap()
        let save = app.buttons[AccessibilityID.watchSaveReps]
        XCTAssertTrue(save.appears(timeout: 5), "No se abre el dial")
        assertCentered(save, in: app)
        XCTAssertLessThanOrEqual(save.frame.maxY, app.windows.firstMatch.frame.maxY, "✓ no cabe: \(save.frame)")
        capture(app, "91-reloj-reps")
        XCUIDevice.shared.rotateDigitalCrown(delta: 0.5)
        capture(app, "92-reloj-reps-cambiadas")
        let next = app.buttons[AccessibilityID.watchNextSeries]
        XCTAssertTrue(next.isEnabled)
        next.tap()
        XCTAssertFalse(next.isEnabled, "En la última serie no hay siguiente")
        capture(app, "93-reloj-reps-siguiente")
        save.tap()
        XCTAssertTrue(second.appears(timeout: 5), "No vuelve al entreno")
        XCTAssertGreaterThan(reps(second.label), reps(before), "La corona hacia arriba no suma")
        capture(app, "94-reloj-reps-guardadas")
    }

    /// Descansando, la corona (aquí, deslizar) mira otro ejercicio, y un toque en cualquier sitio
    /// termina el descanso en el que se está haciendo. Con el tiempo de la demo parado: mirando no
    /// pasan los 4 segundos.
    @MainActor
    func testMirarOtroDescansando() {
        let app = launchDemo(LaunchArgument.watchRest.rawValue, "30")
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 20))
        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let mine = app.staticTexts["Press Banca"], other = app.staticTexts["Curl Bíceps"]
        XCTAssertTrue(mine.isShown(in: exercises))
        capture(app, "84-reloj-descanso-a-medias")
        exercises.swipeUp()
        XCTAssertTrue(other.becomesShown(in: exercises, timeout: 5))
        capture(app, "85-reloj-mirando-otro")
        other.tap()
        XCTAssertTrue(app.staticTexts["toca para descansar"].appears(timeout: 5))
        XCTAssertTrue(mine.becomesShown(in: exercises, timeout: 5), "Mirar otro ha cambiado el ejercicio que se está haciendo")
        XCTAssertFalse(other.isShown(in: exercises))
    }

    /// Con el tiempo corriendo, a los 4 segundos vuelve solo el que se está haciendo. No se comprueba
    /// que llegue a verse el otro (lo hace el test de arriba): en una máquina lenta ya habría vuelto.
    @MainActor
    func testVuelveElSuyoDescansando() {
        let app = launchDemo()
        let exercises = app.descendants(matching: .any)[AccessibilityID.watchExercises].firstMatch
        let mine = app.staticTexts["Press Banca"], other = app.staticTexts["Curl Bíceps"]
        XCTAssertTrue(mine.appears(timeout: 20))
        app.buttons[AccessibilityID.watchRest].tap()
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 5))
        exercises.swipeUp()
        XCTAssertTrue(mine.becomesShown(in: exercises, timeout: 15), "No vuelve al ejercicio que se está haciendo")
        XCTAssertFalse(other.isShown(in: exercises))
    }

    @MainActor
    func testDescansoCumplido() {
        let app = launchDemo(LaunchArgument.watchRest.rawValue, "95")
        XCTAssertTrue(app.staticTexts["A por la siguiente"].appears(timeout: 20))
        capture(app, "86-reloj-descanso-cumplido")
    }

    @MainActor
    func testMunecaBajada() {
        let app = launchDemo(LaunchArgument.watchWristDown.rawValue)
        XCTAssertTrue(app.staticTexts["Press Banca"].appears(timeout: 20))
        capture(app, "87-reloj-muneca-bajada")
        app.buttons[AccessibilityID.watchRest].tap()
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 5))
        capture(app, "88-reloj-muneca-bajada-descanso")
    }

    @MainActor
    func testLetraGrande() {
        let app = launchDemo(LaunchArgument.watchLargeText.rawValue)
        XCTAssertTrue(app.staticTexts["Press Banca"].appears(timeout: 20))
        capture(app, "89-reloj-letra-grande")
        app.buttons[AccessibilityID.watchRest].tap()
        XCTAssertTrue(app.staticTexts["Descanso"].appears(timeout: 5))
        capture(app, "90-reloj-letra-grande-descanso")
    }
}

private extension XCUIElement {
    /// Cae dentro de `container` (la parte visible de una lista).
    func isShown(in container: XCUIElement) -> Bool {
        exists && container.frame.intersection(frame).height > 1
    }

    func becomesShown(in container: XCUIElement, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if isShown(in: container) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return isShown(in: container)
    }
}
