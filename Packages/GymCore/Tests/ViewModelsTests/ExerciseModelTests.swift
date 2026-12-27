import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

/// La ficha de un ejercicio (#133, #138).
@MainActor
@Suite("Ficha de un ejercicio")
struct ExerciseModelTests {
    private func model(_ exercise: ExerciseID, from routine: RoutineID? = nil, _ data: TrainingData = PWATestDB.data,
                       openSession: @escaping @MainActor (LocalDate) -> Void = { _ in }) async -> ExerciseModel {
        let base = await AppHarness.start(local: data)
        return ExerciseModel(exercise: exercise, from: routine, app: base.app, clock: base.clock, openSession: openSession)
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

    @Test("la gráfica lleva toda la historia, sin elegir fechas, y empieza en el peso")
    func wholeHistory() async {
        let model = await model("press_banca")
        #expect(model.measures == [.weight, .totalReps, .e1RM])
        #expect(model.measure == .weight)
        #expect(model.chart?.points.map(\.value) == [50, 60])
        #expect(model.chart?.dateRange == SyncFixtures.day("2024-01-05")...SyncFixtures.day("2024-01-08"))
        #expect(model.chartLabel == "Gráfica de peso: de 50 kg el 5 ene 2024 a 60 kg el 8 ene 2024")
    }

    @Test("sin peso solo se ofrecen las reps")
    func bodyweight() async {
        let model = await model("remo", withRow([10, 8], weight: 0))
        #expect(model.measures == [.totalReps])
        #expect(model.measure == .totalReps)
        #expect(model.chart?.points.map(\.value) == [18])
        #expect(model.chartLabel == "Gráfica de repeticiones totales: 18 reps el 20 oct")
    }

    /// Un ejercicio nuevo con una sola sesión, el 20 de octubre.
    private func withRow(_ reps: [Int?], weight: Double) -> TrainingData {
        data(adding: [("2026-10-20", ExerciseLog(exerciseID: "remo", series: reps.count, targetReps: 10, actualReps: reps, weight: weight))])
    }

    @Test("tocar elige la sesión más cercana y enseña lo que se hizo")
    func tap() async {
        let model = await model("press_banca")
        #expect(model.selectedPoint == nil)
        model.tap(near: SyncFixtures.day("2024-01-07"))
        #expect(model.selectedPoint == ExerciseModel.SelectedPoint(date: SyncFixtures.day("2024-01-08"), summary: "60 kg · 10·10·8", detail: "8 ene 2024"))
        model.tap(near: SyncFixtures.day("2024-01-08"))
        #expect(model.selectedPoint == nil)
    }

    @Test("cambiar de medida conserva el punto elegido")
    func keepsThePoint() async {
        let model = await model("press_banca")
        model.tap(near: SyncFixtures.day("2024-01-08"))
        model.choose(.totalReps)
        #expect(model.chart?.points.map(\.value) == [28])
        #expect(model.selectedPoint?.detail == "8 ene 2024 · 28 reps")
        model.choose(.e1RM)
        #expect(model.selectedPoint?.detail == "8 ene 2024 · e1RM: 80 kg")
    }

    @Test("si la medida nueva no tiene esa sesión, el punto vuelve con la de antes")
    func pointWithoutValue() async {
        let model = await model("press_banca")
        model.tap(near: SyncFixtures.day("2024-01-05"))  // sin reps apuntadas
        model.choose(.totalReps)
        #expect(model.selectedPoint == nil)
        model.choose(.weight)
        #expect(model.selectedPoint?.date == SyncFixtures.day("2024-01-05"))
    }

    // MARK: - La mejor marca

    @Test("el peso más alto y las mejores reps con ese peso")
    func best() async {
        let more = data(adding: [
            ("2024-02-01", SyncFixtures.pressLog([10, 10, 10])), ("2024-02-08", SyncFixtures.pressLog([12, 12, 12], weight: 55)),
        ])
        #expect(await model("press_banca", more).figures == [
            ExerciseModel.Figure(value: "60 kg", label: "tu peso más alto"),
            ExerciseModel.Figure(value: "30", label: "reps con ese peso (10·10·10)"),
        ])
    }

    @Test("sin peso, solo las reps")
    func bestBodyweight() async {
        #expect(await model("remo", withRow([10, 8], weight: 0)).figures
            == [ExerciseModel.Figure(value: "18", label: "reps en tu mejor sesión (10·8)")])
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
        #expect(model.sessions.map(\.day) == ["8 ene 2024", "5 ene 2024"])
        #expect(model.chart?.points.map(\.value) == [50, 60])
        #expect(model.figures.first?.value == "60 kg")
    }

    @Test("cómo estaba hace 3 meses, si hay una sesión de entonces")
    func lookBack() async {
        let then = data(adding: [("2026-07-20", SyncFixtures.pressLog(weight: 55)), ("2026-10-20", SyncFixtures.pressLog())])
        #expect(await model("press_banca", then).lookBack?.day == "20 jul")
        #expect(await model("press_banca", then).lookBack?.summary == "55 kg · 10·10·8")
        #expect(await model("press_banca").lookBack == nil)
    }

    @Test("con una sesión, un punto, sus cifras y su fila")
    func oneSession() async {
        let model = await model("remo", withRow([10, 9, 8], weight: 40))
        #expect(model.chart?.points.map(\.value) == [40])
        #expect(model.chartLabel == "Gráfica de peso: 40 kg el 20 oct")
        #expect(model.figures.map(\.value) == ["40 kg", "27"])
        #expect(model.sessions.map(\.summary) == ["40 kg · 10·9·8"])
        #expect(!model.isEmpty)
    }

    @Test("sin ninguna no hay nada que pintar, y se explica")
    func withoutHistory() async {
        let model = await model("ejercicio_sin_historial")
        #expect(model.isEmpty)
        #expect(model.measures.isEmpty)
        #expect(model.chart == nil)
        #expect(model.chartLabel == nil)
        #expect(model.figures.isEmpty)
        #expect(model.sessions.isEmpty)
        #expect(model.lookBack == nil)
    }

    @Test("tocar una sesión la abre en el Historial")
    func session() async {
        var opened: [LocalDate] = []
        await model("press_banca", openSession: { opened.append($0) }).openSession(SyncFixtures.day("2024-01-08"))
        #expect(opened == [SyncFixtures.day("2024-01-08")])
    }
}

@MainActor
@Suite("Todos los ejercicios")
struct AllExercisesModelTests {
    @Test("los que tienen historial, por nombre, con el color de su primera rutina")
    func rows() async {
        let base = await AppHarness.start(local: PWATestDB.data)
        let rows = AllExercisesModel(app: base.app).rows
        #expect(rows.map(\.name) == ["Curl Bíceps", "Press Banca", "Sentadilla"])
        #expect(rows.map(\.day) == [.day1, .day1, .day2])
        #expect(rows.first?.group == .biceps)
    }

    @Test("uno que ya no está en ninguna rutina también sale, sin color")
    func former() async {
        var data = PWATestDB.data
        data.routines.removeAll { $0.id == "DIA1" }
        let base = await AppHarness.start(local: data)
        let curl = AllExercisesModel(app: base.app).rows.first { $0.exerciseID == "curl_biceps" }
        #expect(curl != nil)
        #expect(curl?.day == nil)
    }
}
