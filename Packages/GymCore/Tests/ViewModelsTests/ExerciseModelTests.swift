import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

/// La ficha de un ejercicio (#133, #138).
@MainActor
@Suite("Ficha de un ejercicio")
struct ExerciseModelTests {
    private func model(_ exercise: ExerciseID, from routine: RoutineID? = nil, on day: String? = nil, _ data: TrainingData = PWATestDB.data) async -> ExerciseModel {
        let base = await AppHarness.start(local: data)
        return ExerciseModel(exercise: exercise, from: routine, on: day.map(SyncFixtures.day), app: base.app, clock: base.clock)
    }

    @Test("el nombre y el grupo del ejercicio")
    func header() async {
        let model = await model("press_banca")
        #expect(model.name == "Press Banca")
        #expect(model.group == .pecho)
        #expect(model.groupName == "Pecho")
    }

    @Test("el color es el del día desde el que se abre")
    func day() async {
        #expect(await model("press_banca", from: "DIA3").day == .day3)
        #expect(await model("press_banca").day == .day1)
    }

    /// `PWATestDB` con más sesiones de Press Banca.
    private func data(adding sessions: [(String, ExerciseLog)]) -> TrainingData {
        var data = PWATestDB.data
        data.history += sessions.map { Session(date: SyncFixtures.day($0.0), routineID: "DIA1", completed: true, logs: [$0.1]) }
        return data
    }

    // MARK: - La gráfica

    @Test("la gráfica lleva toda la historia, sin elegir fechas")
    func wholeHistory() async {
        let model = await model("press_banca")
        model.choose(.measure(.weight))
        #expect(model.chart?.points.map(\.value) == [50, 60])
        #expect(model.chart?.dateRange == SyncFixtures.day("2024-01-05")...SyncFixtures.day("2024-01-08"))
        #expect(model.chartLabel == "Gráfica de peso: de 50 kg el 5 ene 2024 a 60 kg el 8 ene 2024")
    }

    @Test("sin peso solo se ofrecen las reps")
    func bodyweight() async {
        let model = await model("remo", withRow([10, 8], weight: 0))
        #expect(model.tabs == [.recent, .measure(.totalReps)])
        model.choose(.measure(.totalReps))
        #expect(model.chart?.points.map(\.value) == [18])
        #expect(model.chartLabel == "Gráfica de repeticiones totales: 18 reps el 20 oct")
    }

    /// Un ejercicio nuevo con una sola sesión, el 20 de octubre.
    private func withRow(_ reps: [Int?], weight: Double) -> TrainingData {
        data(adding: [("2026-10-20", ExerciseLog(exerciseID: "remo", series: reps.count, targetReps: 10, actualReps: reps, weight: weight))])
    }

    @Test("tocar elige la sesión más cercana y la enseña; fuera de la gráfica sigue la misma")
    func selectPoint() async {
        let model = await model("press_banca")
        model.choose(.measure(.weight))
        model.selectPoint(near: SyncFixtures.day("2024-01-06"))
        #expect(model.shown?.date == SyncFixtures.day("2024-01-05"))
        #expect(model.shown?.weight == "50 kg")
        model.selectPoint(near: SyncFixtures.day("2024-01-07"))
        #expect(model.shown?.weight == "60 kg")
        #expect(model.shown?.series.map(\.reps) == ["10", "10", "8"])
        #expect(model.shown?.spoken == "8 ene 2024, 60 kg, 10, 10, 8 repeticiones")
        model.selectPoint(near: SyncFixtures.day("2024-01-08"))
        model.selectPoint(near: nil)
        #expect(model.shown?.date == SyncFixtures.day("2024-01-08"), "Ni otro toque en la misma ni uno fuera la quitan")
    }

    @Test("en el peso dice cómo fue; en el e1RM y las reps totales, su valor")
    func titleOfEachMeasure() async {
        let model = await model("press_banca", data(adding: [("2026-10-20", SyncFixtures.pressLog([10, 10, 8]))]))
        model.choose(.measure(.weight))
        #expect(model.shown?.title == "Te faltan 2 reps")
        #expect(model.shown?.meetsTarget == false)
        model.choose(.measure(.e1RM))
        #expect(model.shown?.title == "e1RM 80 kg")
        #expect(model.shown?.meetsTarget == nil)

        let bodyweight = await self.model("remo", withRow([10, 8], weight: 0))
        bodyweight.choose(.measure(.totalReps))
        #expect(bodyweight.shown?.title == "18 reps")
        #expect(bodyweight.shown?.weight == nil)
    }

    @Test("cambiar de pestaña conserva la sesión que se mira")
    func keepsTheSession() async {
        let model = await model("press_banca", eight)
        model.selectBar(2)
        model.choose(.measure(.weight))
        #expect(model.shown?.date == SyncFixtures.day("2026-10-05"))
        model.selectPoint(near: SyncFixtures.day("2026-10-07"))
        model.choose(.measure(.e1RM))
        #expect(model.shown?.date == SyncFixtures.day("2026-10-07"))
        model.choose(.recent)
        #expect(model.strip?.selectedBar == 4)
    }

    @Test("si la pestaña no tiene esa sesión, la del plan, y vuelve con la de antes")
    func sessionMissingInTab() async {
        let model = await model("press_banca", data(adding: [
            ("2026-10-10", SyncFixtures.pressLog([10, 10, 9])), ("2026-10-20", SyncFixtures.pressLog([nil, nil, nil])),
        ]))
        model.choose(.measure(.weight))
        model.selectPoint(near: SyncFixtures.day("2026-10-20"))  // con series, pero sin reps apuntadas: no hay e1RM
        #expect(model.shown?.title == "Con series sin apuntar")
        for tab in [ExerciseTab.measure(.e1RM), .recent] {
            model.choose(tab)
            #expect(model.shown?.date == SyncFixtures.day("2026-10-10"))
        }
        model.choose(.measure(.weight))
        #expect(model.shown?.date == SyncFixtures.day("2026-10-20"))
    }

    @Test("sin sesión de la que salga el plan, la última")
    func withoutPlan() async {
        let model = await model("press_banca")
        #expect(model.shown?.date == SyncFixtures.day("2024-01-08"))
        model.choose(.measure(.weight))
        #expect(model.shown?.date == SyncFixtures.day("2024-01-08"))
    }

    // MARK: - «Últimas»

    @Test("se abre en las últimas sesiones, y con peso no se ofrecen las reps totales")
    func startsInRecent() async {
        let model = await model("press_banca")
        #expect(model.tab == .recent)
        #expect(model.tabs == [.recent, .measure(.weight), .measure(.e1RM)])
        #expect(model.chart == nil)
    }

    @Test("dice lo que falta y en qué serie, en la sesión de la que sale el plan")
    func whatIsMissing() async throws {
        let model = await model("press_banca", data(adding: [
            ("2026-10-10", SyncFixtures.pressLog([10, 10, 9])), ("2026-10-20", SyncFixtures.pressLog([10, 7, 8])),
        ]))
        let plan = try #require(model.shown)
        #expect(plan.title == "Te falta 1 rep")
        #expect(plan.meetsTarget == false)
        #expect(plan.weight == "60 kg")
        #expect(plan.spokenDetail == "10 oct, objetivo 10")
        #expect(plan.series.map(\.reps) == ["10", "10", "9"])
        #expect(plan.series.map(\.meetsTarget) == [true, true, false])
        #expect(plan.series.map(\.spoken) == ["Serie 1, 10, cumple", "Serie 2, 10, cumple", "Serie 3, 9, falta 1"])
        #expect(model.strip?.selectedBar == 4)
    }

    @Test("tocar una barra enseña su sesión; un hueco no cambia nada")
    func selectBar() async throws {
        let model = await model("press_banca", data(adding: [
            ("2026-10-10", SyncFixtures.pressLog([10, 10, 9])), ("2026-10-20", SyncFixtures.pressLog([10, 7, 8])),
        ]))
        model.selectBar(5)
        let latest = try #require(model.shown)
        #expect(latest.title == "Faltaron 5 reps")
        #expect(latest.date == SyncFixtures.day("2026-10-20"))
        #expect(model.strip?.selectedBar == 5)
        model.selectBar(0)
        model.selectBar(nil)
        #expect(model.shown == latest)
        model.selectBar(3)
        #expect(model.shown?.date == SyncFixtures.day("2024-01-08"))
    }

    @Test("si después se fue a por más reps, el plan se mide con ese objetivo")
    func raisedTarget() async throws {
        func log(_ target: Int, _ reps: [Int?]) -> ExerciseLog {
            ExerciseLog(exerciseID: "press_banca", series: 4, targetReps: target, actualReps: reps, weight: 60)
        }
        let model = await model("press_banca", data(adding: [("2026-10-10", log(9, [9, 9, 9, 9])), ("2026-10-20", log(10, [10, 9, 8, 8]))]))
        let plan = try #require(model.shown)
        #expect(plan.title == "Te faltan 4 reps")
        #expect(plan.spokenDetail == "10 oct, objetivo 10")
    }

    // Desde el Historial (decisión del usuario, 2026-12-29).

    @Test("desde una sesión se abre en ella y no en la del plan, y tocar otra la cambia")
    func openedFromSession() async {
        let model = await model("press_banca", on: "2026-10-20", data(adding: [
            ("2026-10-10", SyncFixtures.pressLog([10, 10, 9])), ("2026-10-20", SyncFixtures.pressLog([10, 7, 8])),
        ]))
        #expect(model.shown?.title == "Faltaron 5 reps")
        #expect(model.strip?.selectedBar == 5)
        model.selectBar(4)
        #expect(model.shown?.title == "Te falta 1 rep")
    }

    /// Ocho sesiones seguidas, del 1 al 8 de octubre.
    private var eight: TrainingData { data(adding: (1...8).map { ("2026-10-0\($0)", SyncFixtures.pressLog([10, 10, 9])) }) }

    @Test("desde una de las seis últimas, las barras son las mismas de siempre")
    func openedFromRecentSession() async {
        let model = await model("press_banca", on: "2026-10-04", eight)
        #expect(model.strip?.bars.map(\.dateLabel) == ["3/10", "4/10", "5/10", "6/10", "7/10", "8/10"])
        #expect(model.strip?.selectedBar == 1)
    }

    @Test("desde una más antigua, las barras acaban en ella")
    func openedFromOldSession() async {
        let model = await model("press_banca", on: "2026-10-02", eight)
        #expect(model.strip?.bars.map(\.dateLabel).suffix(2) == ["1/10", "2/10"])
        #expect(model.shown?.date == SyncFixtures.day("2026-10-02"))
        #expect(model.strip?.selectedBar == 5)
    }

    @Test("desde una sesión sin reps, en la del plan")
    func openedFromEmptySession() async {
        let model = await model("press_banca", on: "2026-10-20", data(adding: [
            ("2026-10-10", SyncFixtures.pressLog([10, 10, 9])), ("2026-10-20", SyncFixtures.pressLog([nil, nil, nil])),
        ]))
        #expect(model.shown?.date == SyncFixtures.day("2026-10-10"))
    }

    @Test("con el entreno de hoy ya hecho, cuenta")
    func doneToday() async throws {
        let model = await model("press_banca", data(adding: [
            ("2026-10-20", SyncFixtures.pressLog([10, 10, 9])), (SyncFixtures.today.iso, SyncFixtures.pressLog([10, 10, 10])),
        ]))
        #expect(model.shown?.title == "Toca subir")
        #expect(model.shown?.meetsTarget == true)
    }

    // MARK: - Las sesiones

    @Test("las últimas sesiones, la más reciente primero, con su récord")
    func sessions() async {
        let rows = await model("press_banca", data(adding: [("2026-10-20", SyncFixtures.pressLog([10, 10, 10]))])).sessions
        #expect(rows.map(\.day) == ["20 oct", "8 ene 2024", "5 ene 2024"])
        #expect(rows.map(\.summary) == ["60 kg · 10·10·10", "60 kg · 10·10·8", "50 kg · —·—·—"])
        #expect(rows.map(\.isRecord) == [true, false, false])
        #expect(rows[0].spoken == "20 oct, 60 kg, 10, 10, 10 repeticiones, récord de repeticiones")
    }

    @Test("como mucho las diez últimas")
    func sessionLimit() async {
        let many = (1...12).map { ("2026-09-\($0 < 10 ? "0" : "")\($0)", SyncFixtures.pressLog()) }
        let rows = await model("press_banca", data(adding: many)).sessions
        #expect(rows.count == 10)
        #expect(rows.first?.day == "12 sept")
    }

    @Test("lo saltado y el entreno en curso no entran en nada")
    func skippedAndActive() async {
        var data = PWATestDB.data
        var skipped = SyncFixtures.pressLog(weight: 90)
        skipped.skipped = true
        data.history.append(Session(date: SyncFixtures.day("2026-10-20"), routineID: "DIA1", completed: true, logs: [skipped]))
        data.history.append(Session(date: SyncFixtures.today, routineID: "DIA1", completed: false, logs: [SyncFixtures.pressLog(weight: 95)]))
        let model = await model("press_banca", data)
        #expect(model.strip?.bars.map(\.dateLabel).suffix(2) == ["", "8/1"])
        model.choose(.measure(.weight))
        #expect(model.sessions.map(\.day) == ["8 ene 2024", "5 ene 2024"])
        #expect(model.chart?.points.map(\.value) == [50, 60])
    }

    @Test("cómo estaba hace 3 meses, si hay una sesión de entonces")
    func lookBack() async {
        let then = data(adding: [("2026-07-20", SyncFixtures.pressLog(weight: 55)), ("2026-10-20", SyncFixtures.pressLog())])
        let old = await model("press_banca", then)
        #expect(old.lookBack == nil, "En «Últimas», no")
        old.choose(.measure(.weight))
        #expect(old.lookBack?.day == "20 jul")
        #expect(old.lookBack?.summary == "55 kg · 10·10·8")
        let recent = await model("press_banca")
        recent.choose(.measure(.weight))
        #expect(recent.lookBack == nil)
    }

    @Test("con una sesión, un punto y su fila")
    func oneSession() async {
        let model = await model("remo", withRow([10, 9, 8], weight: 40))
        #expect(model.strip?.selectedBar == 5)
        model.choose(.measure(.weight))
        #expect(model.chart?.points.map(\.value) == [40])
        #expect(model.chartLabel == "Gráfica de peso: 40 kg el 20 oct")
        #expect(model.shown?.weight == "40 kg")
        #expect(model.sessions.map(\.summary) == ["40 kg · 10·9·8"])
        #expect(!model.isEmpty)
    }

    @Test("sin ninguna no hay nada que pintar, y se explica")
    func withoutHistory() async {
        let model = await model("ejercicio_sin_historial")
        #expect(model.isEmpty)
        #expect(model.tabs.isEmpty)
        #expect(model.shown == nil)
        #expect(model.strip == nil)
        #expect(model.chart == nil)
        #expect(model.chartLabel == nil)
        #expect(model.sessions.isEmpty)
        #expect(model.lookBack == nil)
    }
}
