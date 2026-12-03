import Domain
import Presentation
import Testing

// Las reps se separan con «·» y la serie vacía es «—» (cambiado con la aprobación del usuario,
// 2026-10-27; en la PWA, «10-8-10» y «10---8»).

// Port de tests/unit/builders.test.js: la tira "Últimas sesiones" de cada ejercicio y los chips de
// reps. En la PWA se comprueba el HTML; aquí, el contenido de la tira.
//
// La tira cambió de diseño con la aprobación del usuario (2026-12-03): cada barra son las reps
// hechas con una raya en el objetivo, en una escala común recortada, sin colores ni delta «vs
// última». Los tests del delta y de los niveles por e1RM de la PWA están en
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

@Suite("buildChipValues")
struct ChipValuesTests {
    @Test("centra ventana de 5 alrededor del valor")
    func centered() { #expect(RepChips.values(around: 8) == [6, 7, 8, 9, 10]) }

    @Test("current=1 → borde inferior clampado a 0, desliza hacia arriba")
    func one() { #expect(RepChips.values(around: 1) == [0, 1, 2, 3, 4]) }

    @Test("current=0 → ventana desde 0")
    func zero() { #expect(RepChips.values(around: 0) == [0, 1, 2, 3, 4]) }

    @Test("current=2 → borde a 0, no negativos")
    func two() { #expect(RepChips.values(around: 2) == [0, 1, 2, 3, 4]) }

    @Test("current alto → ventana centrada sin clamp")
    func high() { #expect(RepChips.values(around: 20) == [18, 19, 20, 21, 22]) }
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
    private let session = StripBar(kind: .session(StripSession(done: 0.5, target: 0.6, isCurrent: true, weightLabel: nil, startsNewWeight: false,
                                                               targetReps: 30, detail: BarDetail(e1RM: "e1RM 80 kg", done: "60 kg · 10·10·8"))),
                                   dateLabel: "1/6")

    @Test("el bocadillo: el peso y las reps arriba, el e1RM debajo")
    func bubble() {
        #expect(session.bubble?.main == "60 kg · 10·10·8")
        #expect(session.bubble?.secondary == "e1RM 80 kg")
        let oneLine = StripBar(kind: .session(StripSession(done: 0.5, target: 0.6, isCurrent: false, weightLabel: nil, startsNewWeight: false,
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

@Suite("Escala y raya de la tira")
struct StripScaleTests {
    @Test("arriba, el mayor de lo hecho y del objetivo; abajo, 2 reps por debajo de la sesión más baja")
    func range() {
        #expect(HistoryStrip.scale([done(28, 11, [9, 9, 9, 9]), done(28, 11, [11, 11, 10, 10])]) == 34...44)
    }

    @Test("el recorrido mide 8 reps como poco")
    func minimumSpan() {
        #expect(HistoryStrip.scale([done(30, 9, [9, 9, 9, 8])]) == 28...36)
    }

    @Test("una sesión a medias no hunde el suelo")
    func partialIgnored() {
        #expect(HistoryStrip.scale([done(30, 9, [9, 9, 9, 9]), done(30, 9, [9, nil, nil, nil])]) == 28...36)
    }

    @Test("una raya por debajo de lo hecho también cabe en la escala")
    func targetBelowDone() {
        #expect(HistoryStrip.scale([done(20, 8, [12, 12, 12])]) == 22...36)
    }

    @Test("el suelo nunca baja de 0, y el recorrido sigue siendo de 8")
    func neverBelowZero() {
        #expect(HistoryStrip.scale([done(10, 3, [3])]) == 0...8)
    }

    /// El press inclinado del usuario: 28 kg hasta el 18/11 y 30 kg desde el 25/11.
    private func pressInclinado() throws -> HistoryStripContent {
        let sessions = history([
            ("2026-10-29", done(28, 11, [11, 11, 10, 10])),
            ("2026-11-11", done(28, 12, [12, 11, 9, 8])),
            ("2026-11-18", done(28, 12, [12, 12, 9, 8])),
            ("2026-11-25", done(30, 9, [9, 8, 7, 8])),
        ])
        return try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, 9, 9, 8]), anchor: day("2026-12-02")))
    }

    @Test("caso real: la barra de hoy, a una rep de su raya, en una escala de 30 a 48 reps")
    func realCase() throws {
        let strip = try pressInclinado()
        let today = try #require(session(strip.bars.last))
        #expect(abs(today.done - 5.0 / 18) < 0.0001)
        #expect(abs(today.target - 6.0 / 18) < 0.0001)
        #expect(today.isCurrent)
        let first = try #require(session(strip.bars[1]))
        #expect(abs(first.done - 12.0 / 18) < 0.0001)
        #expect(abs(first.target - 14.0 / 18) < 0.0001)
        #expect(first.done > session(strip.bars[2])!.done)
    }

    @Test("el peso, escrito en la primera sesión y donde cambia, con la separación delante del cambio")
    func weightLabels() throws {
        let sessions = try pressInclinado().bars.compactMap(session)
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

    @Test("una sola sesión: barra y raya dentro de la escala")
    func single() throws {
        let strip = try #require(HistoryStrip.make(history: [], exercise: "press", current: done(30, 9, [9, 9, 9, 8]), anchor: day("2026-12-02")))
        let today = try #require(session(strip.bars.last))
        #expect(today.done > 0 && today.done < today.target && today.target == 1)
        #expect(today.weightLabel == "30 kg")
    }

    @Test("la sesión de hoy a medias se recorta a 0 si queda por debajo del suelo")
    func partialToday() throws {
        let sessions = history([("2026-11-25", done(30, 9, [9, 9, 9, 9]))])
        let strip = try #require(HistoryStrip.make(history: sessions, exercise: "press", current: done(30, 9, [9, nil, nil, nil]), anchor: day("2026-12-02")))
        #expect(try #require(session(strip.bars.last)).done == 0)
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
