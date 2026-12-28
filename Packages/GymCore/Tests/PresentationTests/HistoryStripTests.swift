import Domain
import Presentation
import Testing

// Las reps se separan con «·» y la serie vacía es «—» (cambiado con la aprobación del usuario,
// 2026-10-27; en la PWA, «10-8-10» y «10---8»).

// Port de tests/unit/builders.test.js: la tira "Últimas sesiones" de cada ejercicio. En la PWA se
// comprueba el HTML; aquí, el contenido de la tira. Los chips de reps ya no existen, los sustituye el
// − / + (decisión del usuario, 2026-12-27): sus tests están en docs/pwa-tests-no-aplican.tsv.
//
// La tira cambió de diseño con la aprobación del usuario (2026-12-03): cada barra son las reps
// hechas en una escala común recortada, sin colores ni delta «vs última». Los tests del delta y de los niveles por e1RM de la PWA están en
// docs/pwa-tests-no-aplican.tsv.

private func day(_ iso: String) -> LocalDate { LocalDate(iso: iso)! }

/// `dbWith` de la PWA: una sesión terminada por fecha con un log de `press`.
private func history(_ logsByDate: [(String, ExerciseLog)]) -> [Session] {
    logsByDate.map { Session(date: day($0.0), routineID: "DIA1", completed: true, logs: [$0.1]) }
}

private func log(series: Int, expected: Int, actual: [Int?], weight: Double, skipped: Bool = false) -> ExerciseLog {
    ExerciseLog(exerciseID: "press", series: series, targetReps: expected, actualReps: actual, weight: weight, skipped: skipped)
}

/// La sesión de una barra, o `nil` si es un hueco o una saltada.
func session(_ bar: StripBar?) -> StripSession? {
    if case .session(let session) = bar?.kind { return session }
    return nil
}

private func pullup(_ weight: Double, _ actual: [Int?]) -> ExerciseLog {
    log(series: actual.count, expected: 10, actual: actual, weight: weight)
}

@Suite("buildHistoryStripHtml con saltados")
struct HistoryStripSkippedTests {
    @Test("pinta la sesión saltada como columna fantasma en su sitio")
    func skippedColumn() throws {
        let sessions = history([
            ("2026-06-01", log(series: 3, expected: 8, actual: [8, 8, 8], weight: 80)),
            ("2026-06-08", log(series: 3, expected: 8, actual: [0, 0, 0], weight: 0, skipped: true)),
        ])
        let current = log(series: 3, expected: 8, actual: [9, 9, 9], weight: 85)
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: current, anchor: day("2026-06-15")))
        #expect(strip.bars.map(\.dateLabel).suffix(3) == ["1/6", "8/6", "15/6"])
        #expect(strip.bars[4].kind == .skipped)
    }
}

@Suite("buildHistoryStripHtml con lastre en un ejercicio de peso corporal")
struct HistoryStripWeightedTests {
    // Cambio aprobado por el usuario (2026-12-03): sin delta ni altura por carga; el peso nuevo sale
    // escrito encima de la barra de hoy, con la separación delante. En la PWA: «↑ +5 kg vs última» y
    // la barra actual al máximo.
    @Test("primera sesión lastrada → delta en kg hacia arriba y barra actual al máximo")
    func firstWeighted() throws {
        let sessions = history([
            ("2026-09-14", log(series: 4, expected: 10, actual: [10, 10, 10, 9], weight: 0)),
            ("2026-09-23", log(series: 4, expected: 10, actual: [10, 10, 10, 10], weight: 0)),
        ])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: pullup(5, [8, 8, 7, 7]), anchor: day("2026-10-14")))
        let bar = try #require(session(strip.bars.last))
        #expect(bar.isCurrent)
        #expect(bar.weightLabel == "5 kg")
        #expect(bar.startsNewWeight)
        #expect(try #require(session(strip.bars[3])).weightLabel == "0 kg")
    }
}

@Suite("Tira de historial")
struct HistoryStripTests {
    @Test("seis columnas como mucho, con huecos vacíos delante si hay menos sesiones")
    func columns() throws {
        let sessions = history([("2026-06-01", log(series: 3, expected: 8, actual: [8, 8, 8], weight: 80))])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: log(series: 3, expected: 8, actual: [9, 9, 9], weight: 80), anchor: day("2026-06-08")))
        #expect(strip.bars.count == 6)
        #expect(strip.bars.prefix(4).allSatisfy { $0.kind == .empty })
    }

    @Test("sin sesiones y sin nada hecho hoy no hay tira")
    func empty() {
        #expect(HistoryStrip.make(history: [], exercise: "press", current: log(series: 3, expected: 8, actual: [nil, nil, nil], weight: 0), anchor: day("2026-06-08")) == nil)
    }

    @Test("cada barra dice su e1RM y lo hecho (el tooltip de la PWA)")
    func tooltip() {
        // Los kilos con espacio y coma decimal, como en el resto de la app (la PWA: "80kg",
        // "73.3kg"); cambio aprobado por el usuario, 2026-10-27.
        #expect(HistoryStrip.tooltip(log(series: 3, expected: 10, actual: [10, 10, 8], weight: 60)) == "e1RM 80 kg\n60 kg · 10·10·8")
        #expect(HistoryStrip.tooltip(log(series: 3, expected: 10, actual: [10, 10, 8], weight: 55)) == "e1RM 73,3 kg\n55 kg · 10·10·8")
        #expect(HistoryStrip.tooltip(log(series: 2, expected: 10, actual: [10, nil], weight: 0)) == "10·—")
    }
}

@Suite("Lo que enseña cada barra de la tira")
struct StripBarTests {
    private let session = StripBar(kind: .session(StripSession(done: 0.5, opacity: 1, isCurrent: true, weightLabel: nil, startsNewWeight: false,
                                                               targetReps: 30, detail: BarDetail(e1RM: "e1RM 80 kg", done: "60 kg · 10·10·8"))),
                                   dateLabel: "1/6")

    @Test("el bocadillo: el peso y las reps arriba, el e1RM debajo")
    func bubble() {
        #expect(session.bubble?.main == "60 kg · 10·10·8")
        #expect(session.bubble?.secondary == "e1RM 80 kg")
        let oneLine = StripBar(kind: .session(StripSession(done: 0.5, opacity: 1, isCurrent: false, weightLabel: nil, startsNewWeight: false,
                                                           targetReps: 20, detail: BarDetail(e1RM: nil, done: "10·—"))), dateLabel: "2/6")
        #expect(oneLine.bubble?.main == "10·—")
        #expect(oneLine.bubble?.secondary == nil)
        #expect(StripBar(kind: .skipped, dateLabel: "3/6").bubble == nil)
    }

    @Test("VoiceOver lee el detalle en una línea; sin sesión, la fecha")
    func accessibility() {
        #expect(session.accessibilityText == "e1RM 80 kg · 60 kg · 10·10·8 · objetivo 30 reps")
        #expect(StripBar(kind: .empty, dateLabel: "").accessibilityText == "")
        #expect(StripBar(kind: .skipped, dateLabel: "3/6").accessibilityText == "3/6")
    }

    @Test("solo las sesiones se tocan, y la de hoy se marca")
    func selectable() {
        #expect(session.isSelectable && session.isCurrent)
        #expect(!StripBar(kind: .skipped, dateLabel: "3/6").isSelectable)
        #expect(!StripBar(kind: .empty, dateLabel: "").isCurrent)
    }
}

/// `log` con sus series sacadas de las reps.
private func done(_ weight: Double, _ expected: Int, _ actual: [Int?]) -> ExerciseLog {
    log(series: actual.count, expected: expected, actual: actual, weight: weight)
}

@Suite("Escala, pesos y opacidad de la tira")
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
    private func heavier() throws -> HistoryStripContent {
        let sessions = history([
            ("2026-10-29", done(28, 11, [11, 11, 10, 10])),
            ("2026-11-11", done(28, 12, [12, 11, 9, 8])),
            ("2026-11-18", done(28, 12, [12, 12, 9, 8])),
            ("2026-11-25", done(30, 9, [9, 8, 7, 8])),
        ])
        return try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, 9, 9, 8]), anchor: day("2026-12-02")))
    }

    @Test("un cambio de peso de verdad: la barra de hoy, en una escala de 30 a 42 reps")
    func realCase() throws {
        let strip = try heavier()
        let today = try #require(session(strip.bars.last))
        #expect(abs(today.done - 5.0 / 12) < 0.0001)
        #expect(today.isCurrent)
        let first = try #require(session(strip.bars[1]))
        #expect(first.done == 1)
        #expect(first.done > session(strip.bars[2])!.done)
    }

    @Test("el peso de hoy, entero; el anterior, a la mitad, y los demás, a un cuarto")
    func opacity() throws {
        #expect(try heavier().bars.compactMap(session).map(\.opacity) == [0.5, 0.5, 0.5, 1, 1])
        let sessions = history([
            ("2026-11-04", done(26, 9, [9, 9])), ("2026-11-11", done(28, 9, [9, 9])),
            ("2026-11-18", done(24, 9, [9, 9])), ("2026-11-25", done(30, 9, [9, 9])),
        ])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(28, 9, [9, 9]), anchor: day("2026-12-02")))
        #expect(strip.bars.compactMap(session).map(\.opacity) == [0.25, 1, 0.25, 0.5, 1])
    }

    @Test("el peso, escrito en la primera sesión y donde cambia, con la separación delante del cambio")
    func weightLabels() throws {
        let sessions = try heavier().bars.compactMap(session)
        #expect(sessions.map(\.weightLabel) == ["28 kg", nil, nil, "30 kg", nil])
        #expect(sessions.map(\.startsNewWeight) == [false, false, false, true, false])
    }

    @Test("una saltada en medio no cuenta como cambio de peso")
    func skippedKeepsWeight() throws {
        let sessions = history([
            ("2026-11-11", done(28, 12, [12, 11, 9, 8])),
            ("2026-11-18", log(series: 4, expected: 12, actual: [nil, nil, nil, nil], weight: 0, skipped: true)),
        ])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(28, 12, [12, 12, 9, 8]), anchor: day("2026-11-25")))
        let today = try #require(session(strip.bars.last))
        #expect(today.weightLabel == nil)
        #expect(!today.startsNewWeight)
    }

    @Test("un cambio de peso con una saltada en medio se marca en la sesión del peso nuevo")
    func skippedThenNewWeight() throws {
        let sessions = history([
            ("2026-11-11", done(28, 12, [12, 11, 9, 8])),
            ("2026-11-18", log(series: 4, expected: 12, actual: [nil, nil, nil, nil], weight: 0, skipped: true)),
        ])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, 8, 7, 8]), anchor: day("2026-11-25")))
        let today = try #require(session(strip.bars.last))
        #expect(today.weightLabel == "30 kg")
        #expect(today.startsNewWeight)
    }

    @Test("una sola sesión llena la escala")
    func single() throws {
        let strip = try #require(HistoryStrip.make(history: [], exercise: "press", current: done(30, 9, [9, 9, 9, 9]), anchor: day("2026-12-02")))
        let today = try #require(session(strip.bars.last))
        #expect(today.done == 1)
        #expect(today.opacity == 1)
        #expect(today.weightLabel == "30 kg")
    }

    @Test("la sesión de hoy a medias se recorta a 0 si queda por debajo del suelo")
    func partialToday() throws {
        let sessions = history([("2026-11-25", done(30, 9, [9, 9, 9, 9]))])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, nil, nil, nil]), anchor: day("2026-12-02")))
        #expect(try #require(session(strip.bars.last)).done == 0)
    }
}

// Propio de la app (decisión del usuario, 2026-12-28).
@Suite("El punto del objetivo")
struct StripTargetTests {
    private func strip(_ sessions: [(String, ExerciseLog)], current: ExerciseLog) throws -> [StripSession] {
        try #require(HistoryStrip.make(history: history(sessions), exercise: "press", current: current, anchor: day("2026-12-02"))).bars.compactMap(session)
    }

    @Test("solo con el peso de ahora, y los objetivos de los de antes no estiran la escala")
    func currentWeightOnly() throws {
        let bars = try strip([("2026-11-18", done(28, 12, [12, 12, 9, 8])), ("2026-11-25", done(30, 9, [9, 8, 7, 8]))],
                             current: done(30, 9, [9, 9, 9, 8]))
        #expect(bars.map { $0.target == nil } == [true, false, false])
        #expect(bars[0].done == 1, "41 reps es lo más alto, no las 48 de su objetivo")
    }

    @Test("por encima de la barra, lo que faltó; apoyado en ella, cumplido")
    func gap() throws {
        // La escala va de 28 (36 − 8) a 36.
        let bars = try strip([("2026-11-25", done(30, 9, [9, 9, 9, 9]))], current: done(30, 9, [9, 9, 9, 8]))
        #expect(bars[0].target == StripTarget(level: 1, isMissed: false))
        #expect(bars[0].done == 1)
        #expect(bars[1].target == StripTarget(level: 1, isMissed: true))
        #expect(bars[1].done == 7.0 / 8)
    }

    @Test("pasarse en una serie no compensa otra: el punto toca la barra, pero dice que falta")
    func noCompensation() throws {
        let bar = try #require(try strip([], current: done(30, 9, [12, 8, 9])).last)
        #expect(bar.target == StripTarget(level: bar.done, isMissed: true))
    }

    @Test("las barras de la ficha: las seis últimas, sin ninguna de hoy")
    func sessionBars() {
        let sessions = (1...7).map { ExerciseSession(date: day("2026-11-0\($0)"), log: done(30, 9, [9, 9])) }
        let bars = HistoryStrip.bars(of: sessions)
        #expect(bars.map(\.dateLabel) == ["2/11", "3/11", "4/11", "5/11", "6/11", "7/11"])
        #expect(bars.allSatisfy { !$0.isCurrent })
        #expect(HistoryStrip.bars(of: Array(sessions.prefix(1))).map(\.isSelectable) == [false, false, false, false, false, true])
    }
}

@Suite("Cabecera de la tira")
struct StripStatusTests {
    @Test("falta una rep")
    func oneShort() {
        #expect(HistoryStrip.status(done(30, 9, [9, 9, 9, 8])) == .short(1))
        #expect(StripStatus.short(1).text == "Falta 1 rep")
    }

    @Test("faltan varias, sumadas sobre las series")
    func severalShort() {
        #expect(HistoryStrip.status(done(20, 11, [11, 11, 9])) == .short(2))
        #expect(StripStatus.short(2).text == "Faltan 2 reps")
    }

    @Test("pasarse en una serie no compensa otra")
    func noCompensation() { #expect(HistoryStrip.status(done(20, 11, [12, 10])) == .short(1)) }

    @Test("todas las series llegan: objetivo cumplido")
    func met() {
        #expect(HistoryStrip.status(done(20, 11, [11, 12, 11])) == .met)
        #expect(StripStatus.met.text == "Objetivo cumplido")
    }

    @Test("a medias y sin ninguna corta, nada; con una corta, ya falta")
    func partial() {
        #expect(HistoryStrip.status(done(20, 11, [11, nil, nil])) == nil)
        #expect(HistoryStrip.status(done(20, 11, [9, nil, nil])) == .short(2))
    }

    @Test("saltado o sin nada apuntado, nada")
    func skippedOrEmpty() {
        #expect(HistoryStrip.status(log(series: 3, expected: 11, actual: [nil, nil, nil], weight: 20, skipped: true)) == nil)
        #expect(HistoryStrip.status(done(20, 11, [nil, nil, nil])) == nil)
    }

    @Test("la cabecera de la tira habla de la sesión de hoy")
    func stripStatus() throws {
        let sessions = history([("2026-11-25", done(30, 9, [9, 9, 9, 9]))])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, 9, 9, 8]), anchor: day("2026-12-02")))
        #expect(strip.status == .short(1))
    }
}
