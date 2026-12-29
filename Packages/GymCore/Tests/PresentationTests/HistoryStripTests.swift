import Domain
import Presentation
import Testing

// Las reps se separan con «·» y la serie vacía es «—» (cambiado con la aprobación del usuario,
// 2026-10-27; en la PWA, «10-8-10» y «10---8»).

// Port de tests/unit/builders.test.js: las barras de «Últimas sesiones», que en la app están en la ficha
// del ejercicio y no en la tarjeta (decisión del usuario, 2026-12-29). En la PWA se
// comprueba el HTML; aquí, su contenido. Los chips de reps ya no existen, los sustituye el
// − / + (decisión del usuario, 2026-12-27): sus tests están en docs/pwa-tests-no-aplican.tsv.
//
// La tira cambió de diseño con la aprobación del usuario (2026-12-03): cada barra son las reps
// hechas en una escala común recortada, sin colores ni delta «vs última». Los tests del delta y de los niveles por e1RM de la PWA están en
// docs/pwa-tests-no-aplican.tsv.

private func day(_ iso: String) -> LocalDate { LocalDate(iso: iso)! }

/// Una sesión con sus series sacadas de las reps.
private func done(_ weight: Double, _ expected: Int, _ actual: [Int?]) -> ExerciseLog {
    ExerciseLog(exerciseID: "press", series: actual.count, targetReps: expected, actualReps: actual, weight: weight)
}

private func bars(_ logsByDate: [(String, ExerciseLog)]) -> [StripBar] {
    HistoryStrip.bars(of: logsByDate.map { ExerciseSession(date: day($0.0), log: $0.1) })
}

private func sessions(_ logsByDate: [(String, ExerciseLog)]) -> [StripSession] { bars(logsByDate).compactMap(\.session) }

@Suite("buildHistoryStripHtml con lastre en un ejercicio de peso corporal")
struct HistoryStripWeightedTests {
    // Cambio aprobado por el usuario (2026-12-03): sin delta ni altura por carga; el peso nuevo sale
    // escrito encima de su barra, con la separación delante. En la PWA: «↑ +5 kg vs última» y
    // la barra actual al máximo.
    @Test("primera sesión lastrada → delta en kg hacia arriba y barra actual al máximo")
    func firstWeighted() {
        let shown = sessions([("2026-09-14", done(0, 10, [10, 10, 10, 9])), ("2026-09-23", done(0, 10, [10, 10, 10, 10])),
                              ("2026-10-14", done(5, 10, [8, 8, 7, 7]))])
        #expect(shown.map(\.weightLabel) == ["0 kg", nil, "5 kg"])
        #expect(shown.map(\.startsNewWeight) == [false, false, true])
    }
}

@Suite("Las barras de las últimas sesiones")
struct HistoryStripTests {
    @Test("las seis últimas; con menos, huecos delante")
    func columns() {
        let week = (1...7).map { ("2026-11-0\($0)", done(30, 9, [9, 9])) }
        #expect(bars(week).map(\.dateLabel) == ["2/11", "3/11", "4/11", "5/11", "6/11", "7/11"])
        #expect(bars(Array(week.prefix(1))).map { $0.session != nil } == [false, false, false, false, false, true])
    }

    @Test("VoiceOver lee el e1RM, lo hecho y el objetivo en una línea; en un hueco, nada")
    func accessibility() {
        // Los kilos con espacio y coma decimal, como en el resto de la app (la PWA: "80kg",
        // "73.3kg"); cambio aprobado por el usuario, 2026-10-27.
        let shown = bars([("2026-06-01", done(60, 10, [10, 10, 8])), ("2026-06-08", done(55, 10, [10, 10, 8])),
                          ("2026-06-15", done(0, 10, [10, nil]))])
        #expect(shown.map(\.accessibilityText) == ["", "", "", "e1RM 80 kg · 60 kg · 10·10·8 · objetivo 30 reps",
                                                   "e1RM 73,3 kg · 55 kg · 10·10·8 · objetivo 30 reps", "10·— · objetivo 20 reps"])
    }
}

@Suite("Escala, pesos y opacidad de las barras")
struct StripScaleTests {
    @Test("arriba, lo más alto; abajo, 2 reps por debajo de la sesión más baja")
    func range() {
        #expect(HistoryStrip.scale([done(28, 11, [9, 9, 9, 9]), done(28, 11, [11, 11, 10, 10])]) == 34...42)
        #expect(HistoryStrip.scale([done(28, 11, [8, 8, 8, 8]), done(28, 11, [11, 11, 10, 10])]) == 30...42)
    }

    @Test("el recorrido mide 8 reps como poco")
    func minimumSpan() {
        #expect(HistoryStrip.scale([done(30, 9, [9, 9, 9, 8])]) == 27...35)
    }

    @Test("una sesión a medias no hunde el suelo")
    func partialIgnored() {
        #expect(HistoryStrip.scale([done(30, 9, [9, 9, 9, 9]), done(30, 9, [9, nil, nil, nil])]) == 28...36)
    }

    @Test("el suelo nunca baja de 0, y el recorrido sigue siendo de 8")
    func neverBelowZero() {
        #expect(HistoryStrip.scale([done(10, 3, [3])]) == 0...8)
    }

    /// Un ejercicio que sube de peso: 28 kg hasta el 18/11 y 30 kg desde el 25/11.
    private let heavier = sessions([
        ("2026-10-29", done(28, 11, [11, 11, 10, 10])), ("2026-11-11", done(28, 12, [12, 11, 9, 8])),
        ("2026-11-18", done(28, 12, [12, 12, 9, 8])), ("2026-11-25", done(30, 9, [9, 8, 7, 8])),
        ("2026-12-02", done(30, 9, [9, 9, 9, 8])),
    ])

    @Test("un cambio de peso de verdad: la última barra, en una escala de 30 a 42 reps")
    func realCase() {
        #expect(abs(heavier[4].done - 5.0 / 12) < 0.0001)
        #expect(heavier[0].done == 1)
        #expect(heavier[0].done > heavier[1].done)
    }

    @Test("el peso de la última, entero; el anterior, a la mitad, y los demás, a un cuarto")
    func opacity() {
        #expect(heavier.map(\.opacity) == [0.5, 0.5, 0.5, 1, 1])
        let mixed = sessions([("2026-11-04", done(26, 9, [9, 9])), ("2026-11-11", done(28, 9, [9, 9])), ("2026-11-18", done(24, 9, [9, 9])),
                              ("2026-11-25", done(30, 9, [9, 9])), ("2026-12-02", done(28, 9, [9, 9]))])
        #expect(mixed.map(\.opacity) == [0.25, 1, 0.25, 0.5, 1])
    }

    @Test("el peso, escrito en la primera sesión y donde cambia, con la separación delante del cambio")
    func weightLabels() {
        #expect(heavier.map(\.weightLabel) == ["28 kg", nil, nil, "30 kg", nil])
        #expect(heavier.map(\.startsNewWeight) == [false, false, false, true, false])
    }

    @Test("una sola sesión llena la escala")
    func single() {
        let only = sessions([("2026-12-02", done(30, 9, [9, 9, 9, 9]))])
        #expect(only.map(\.done) == [1])
        #expect(only.map(\.opacity) == [1])
        #expect(only.map(\.weightLabel) == ["30 kg"])
    }

    @Test("una sesión a medias se recorta a 0 si queda por debajo del suelo")
    func partial() {
        #expect(sessions([("2026-11-25", done(30, 9, [9, 9, 9, 9])), ("2026-12-02", done(30, 9, [9, nil, nil, nil]))]).last?.done == 0)
    }
}

// Propio de la app (decisión del usuario, 2026-12-28).
@Suite("El punto del objetivo")
struct StripTargetTests {
    @Test("solo con el peso de la última, y los objetivos de los de antes no estiran la escala")
    func currentWeightOnly() {
        let shown = sessions([("2026-11-18", done(28, 12, [12, 12, 9, 8])), ("2026-11-25", done(30, 9, [9, 8, 7, 8])),
                              ("2026-12-02", done(30, 9, [9, 9, 9, 8]))])
        #expect(shown.map { $0.target == nil } == [true, false, false])
        #expect(shown[0].done == 1, "41 reps es lo más alto, no las 48 de su objetivo")
    }

    @Test("por encima de la barra, lo que faltó; apoyado en ella, cumplido")
    func gap() {
        // La escala va de 28 (36 − 8) a 36.
        let shown = sessions([("2026-11-25", done(30, 9, [9, 9, 9, 9])), ("2026-12-02", done(30, 9, [9, 9, 9, 8]))])
        #expect(shown.map(\.target) == [StripTarget(level: 1, isMissed: false), StripTarget(level: 1, isMissed: true)])
        #expect(shown.map(\.done) == [1, 7.0 / 8])
    }

    @Test("pasarse en una serie no compensa otra: el punto toca la barra, pero dice que falta")
    func noCompensation() throws {
        let bar = try #require(sessions([("2026-12-02", done(30, 9, [12, 8, 9]))]).first)
        #expect(bar.target == StripTarget(level: bar.done, isMissed: true))
    }
}
