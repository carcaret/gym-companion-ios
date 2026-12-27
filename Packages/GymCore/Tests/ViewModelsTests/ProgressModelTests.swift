import Application
import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

/// Los datos de los e2e de Estadísticas: un estancado (Press de Hombros), uno que progresa (Jalón)
/// y uno sin recorrido (Ejercicio Nuevo), con fechas relativas a hoy.
private func statsData() -> TrainingData {
    let today = SyncFixtures.today
    func log(_ id: ExerciseID, _ weight: Double, _ series: Int, _ expected: Int, _ actual: [Int?]) -> ExerciseLog {
        ExerciseLog(exerciseID: id, series: series, targetReps: expected, actualReps: actual, weight: weight)
    }
    func session(_ daysAgo: Int, _ logs: [ExerciseLog]) -> Session {
        Session(date: today.adding(days: -daysAgo), routineID: "DIA1", completed: true, logs: logs)
    }
    return TrainingData(
        catalog: Catalog([
            Exercise(id: "press_hombros", name: "Press de Hombros", group: .hombros),
            Exercise(id: "jalon", name: "Jalon al Pecho", group: .espalda),
            Exercise(id: "nuevo", name: "Ejercicio Nuevo", group: .espalda),
        ]),
        routines: [
            Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_hombros", "jalon", "nuevo"]),
            Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["press_hombros"]),
            Routine(id: "DIA3", name: "Full Body - Día 3", exerciseIDs: ["jalon"]),
        ],
        history: [
            session(28, [log("press_hombros", 18, 3, 11, [11, 11, 10]), log("jalon", 68, 4, 10, [10, 10, 9, 9])]),
            session(21, [log("press_hombros", 18, 3, 11, [11, 11, 10]), log("jalon", 68, 4, 10, [10, 10, 10, 9])]),
            session(14, [log("press_hombros", 18, 3, 11, [11, 10, 10]), log("jalon", 68, 4, 10, [10, 10, 10, 10])]),
            session(7, [log("press_hombros", 18, 3, 11, [11, 11, 10]), log("jalon", 68, 4, 11, [11, 11, 10, 10]), log("nuevo", 0, 3, 9, [9, 9, 8])]),
            session(1, [log("nuevo", 0, 3, 9, [9, 9, 9])]),
        ]
    )
}

/// Progreso con los datos de los e2e de Estadísticas (o los que se pasen), sin GitHub.
@MainActor
private struct ProgressHarness {
    let app: AppModel
    let model: ProgressModel

    /// La ficha que abre una fila.
    func exercise(of row: ProgressModel.ExerciseRow) -> ExerciseModel {
        ExerciseModel(exercise: row.exerciseID, from: nil, app: app, clock: FixedClock(SyncFixtures.today), openSession: { _ in })
    }

    static func make(_ data: TrainingData = statsData()) async -> ProgressHarness {
        let base = await AppHarness.start(local: data)
        return ProgressHarness(app: base.app, model: ProgressModel(app: base.app, clock: base.clock))
    }
}

// tests/e2e/estadisticas.spec.js
@MainActor
@Suite("Estadísticas")
struct StatsTests {
    @Test("la pestaña Progreso muestra las dos tarjetas")
    func twoCards() async {
        let model = await ProgressHarness.make().model
        #expect(!model.allRows.isEmpty)
        #expect(!model.groups.isEmpty)
        #expect([ProgressText.exercisesTitle, ProgressText.groupsTitle] == ["Ejercicios", "Series por semana"])
    }

    @Test("la tarjeta arranca plegada y solo muestra los estancados")
    func collapsed() async {
        let model = await ProgressHarness.make().model
        #expect(!model.isExpanded)
        #expect(model.exercisesSubtitle == "1 de 3 estancados")
        #expect(model.visibleRows.map(\.name) == ["Press de Hombros"])
    }

    @Test("tocar la cabecera de la tarjeta despliega y pliega el resto")
    func expand() async {
        let model = await ProgressHarness.make().model
        model.toggleExpanded()
        #expect(model.isExpanded)
        #expect(model.visibleRows.count == 3)
        model.toggleExpanded()
        #expect(model.visibleRows.count == 1)
    }

    // Desde el rediseño, las reps no se despliegan: están en la ficha que abre la fila (#137).
    @Test("cada fila trae nombre y frase; las reps van colapsadas")
    func rowContent() async {
        let row = await ProgressHarness.make().model.allRows[0]
        #expect(!row.name.isEmpty)
        #expect(!row.phrase.isEmpty)
        #expect(row.route == .exercise(row.exerciseID, from: nil))
    }

    @Test("cada fila lleva su clase de color según el estado")
    func statuses() async {
        let rows = await ProgressHarness.make().model.allRows
        #expect(rows.first?.status == .stalled)
        #expect(rows.last?.status == .noTrack)
        #expect(rows.contains { $0.status == .progressing })
    }

    @Test("el estancado va primero y el ejercicio sin recorrido al final")
    func order() async {
        let rows = await ProgressHarness.make().model.allRows
        #expect(rows.count == 3)
        #expect(rows.first?.name == "Press de Hombros")
        #expect(rows.last?.name == "Ejercicio Nuevo")
        #expect(rows.last?.phrase == "2 sesiones, aún sin recorrido")
    }

    @Test("un ejercicio sin peso no muestra columna de kg")
    func noWeight() async {
        let rows = await ProgressHarness.make().model.allRows
        #expect(rows.last?.weight == nil)
        #expect(rows.first?.weight == "18 kg")
    }

    // En la PWA el botón saltaba a la pestaña Gráficas y ponía un «Volver» propio. En la app se empuja
    // dentro de Progreso y se vuelve con la flecha de iOS o deslizando (decisión del usuario,
    // 2026-10-25); desde el rediseño, la ficha del ejercicio, al tocar su fila (#137).
    @Test("el botón de dentro abre Gráficas con el ejercicio ya seleccionado")
    func openCharts() async {
        let progress = await ProgressHarness.make()
        let row = progress.model.allRows[0]
        let navigation = NavigationModel()
        navigation.select(.progress)
        navigation.open(row.route)
        #expect(navigation.path(of: .progress) == [.exercise(row.exerciseID, from: nil)])
        #expect(progress.exercise(of: row).name == row.name)
    }

    @Test("volver devuelve a Estadísticas")
    func back() async {
        let row = await ProgressHarness.make().model.allRows[0]
        let navigation = NavigationModel()
        navigation.select(.progress)
        navigation.open(row.route)
        navigation.setPath([], of: .progress)
        #expect(navigation.selectedTab == .progress)
        #expect(navigation.path(of: .progress).isEmpty)
    }

    // La franja es de 10–20 series por semana y no de 32–80 en la ventana (4–10 por semana en la
    // PWA; decisión del usuario, 2026-11-02).
    @Test("cada grupo pinta la franja de referencia con sus dos límites")
    func band() async {
        let model = await ProgressHarness.make().model
        #expect(model.referenceBand == 10...20)
        #expect(model.scale > Double(model.referenceBand.upperBound))
        #expect(ProgressText.referenceBand(model.referenceBand) == "10–20 por semana")
    }

    @Test("tocar un grupo despliega y pliega sus ejercicios")
    func toggleGroup() async {
        let model = await ProgressHarness.make().model
        let group = model.groups[0]
        #expect(!group.isOpen)
        model.toggleGroup(group.name)
        #expect(model.groups[0].isOpen)
        #expect(!model.groups[0].exercises.isEmpty)
        model.toggleGroup(group.name)
        #expect(!model.groups[0].isOpen)
    }
}

@MainActor
@Suite("Progreso")
struct ProgressModelTests {
    @Test("sin nada estancado, el subtítulo lo dice con palabras")
    func nothingStalled() {
        #expect(ProgressText.exercisesSubtitle(stalled: 0, total: 3, progressing: 2) == "Nada estancado · 2 progresando")
    }

    @Test("la escala es la de las barras por semana, con margen sobre la franja")
    func scale() async {
        let model = await ProgressHarness.make().model
        #expect(model.scale == 25)
        let empty = await ProgressHarness.make(TrainingData()).model
        #expect(empty.scale == 25)
    }

    @Test("los grupos dicen sus series por semana, y las de cada ejercicio con sus sesiones")
    func groupDetail() async throws {
        let model = await ProgressHarness.make().model
        let back = try #require(model.groups.first { $0.name == "Espalda" })
        #expect(back.directPerWeek == 22.0 / 8)
        #expect(back.perWeek == "2,8")
        #expect(back.exercises.first?.name == "Jalon al Pecho")
        #expect(back.exercises.first?.value == "16 · 4")
    }

    // Las últimas sesiones y «hace 3 meses» las enseña la ficha (#138): aquí, los datos y sus textos.
    @Test("las últimas sesiones de un ejercicio, cada una con su día")
    func recentSessions() {
        let today = SyncFixtures.today
        let sessions = statsData().progress(of: "press_hombros", anchor: today).recentSessions
        #expect(sessions.map { DateText.dayMonth($0.date) } == [-21, -14, -7].map { DateText.dayMonth(today.adding(days: $0)) })
        #expect(sessions.map { LogText.reps($0.reps) } == ["11·11·10", "11·10·10", "11·11·10"])
    }

    @Test("la frase del estancado cuenta las sesiones sin superar el récord")
    func stalledPhrase() async throws {
        let row = try #require(await ProgressHarness.make().model.allRows.first)
        #expect(row.phrase == "3 sesiones sin superar 32 reps")
    }

    // Con el umbral del 2026-11-27 (3 sesiones y 28 días sin superar el récord), Press de Hombros
    // sigue estancado: el récord, hace 28 días, y 3 sesiones sin superarlo.
    @Test("el estancado de los e2e llega al umbral")
    func threshold() async throws {
        let row = try #require(await ProgressHarness.make().model.allRows.first)
        #expect(row.name == "Press de Hombros")
        #expect(row.status == .stalled)
    }

    @Test("la línea de las series desde el récord, solo si cambiaron")
    func setsChange() async throws {
        let identical = try #require(await ProgressHarness.make().model.allRows.first)
        #expect(identical.setsChange == nil)

        var data = statsData()
        data.history[3].logs[0].actualReps = [12, 11, 9]
        let row = try #require(await ProgressHarness.make(data).model.allRows.first)
        #expect(row.status == .stalled)
        #expect(row.setsChange == "1.ª serie 11 → 12 · última 10 → 9")
    }

    @Test("hace 3 meses, con su día, solo si hay una sesión tan antigua")
    func lookBack() throws {
        #expect(statsData().progress(of: "press_hombros", anchor: SyncFixtures.today).lookBack == nil)

        var data = statsData()
        let old = SyncFixtures.today.adding(days: -100)
        data.history.insert(Session(date: old, routineID: "DIA1", completed: true, logs: [
            ExerciseLog(exerciseID: "press_hombros", series: 3, targetReps: 12, actualReps: [12, 12, 12], weight: 16),
        ]), at: 0)
        let lookBack = try #require(data.progress(of: "press_hombros", anchor: SyncFixtures.today).lookBack)
        #expect(lookBack.date == old)
        #expect(LogText.summary(lookBack.log) == "16 kg · 12·12·12")
    }

    @Test("cada fila lleva su miniatura: el grupo y el color de su primera rutina")
    func thumbnail() async {
        let row = await ProgressHarness.make().model.allRows.first
        #expect(row?.group == .hombros)
        #expect(row?.day == .day1)
    }

    @Test("Todos los ejercicios dice cuántos hay, también los que ya no están en ninguna rutina")
    func trainedCount() async {
        var data = statsData()
        data.routines = []
        #expect(await ProgressHarness.make(data).model.trainedCount == 3)
    }

    @Test("las series indirectas van con un decimal como mucho")
    func indirect() {
        #expect(ProgressText.indirectSets(2.5) == "2,5")
        #expect(ProgressText.indirectSets(3) == "3")
        #expect(ProgressText.indirectSets(1.25) == "1,3")
    }
}

// Propio de la app (repaso de la HIG, 2026-10-28): sin nada que comparar, Progreso dice cuál es el
// siguiente paso en vez de «Nada estancado · 0 progresando» y barras a cero.
@MainActor
@Suite("Progreso sin datos")
struct ProgressEmptyTests {
    @Test("sin entrenos no hay progreso que enseñar")
    func empty() async {
        let routines = [Routine(id: "DIA1", name: "Día 1", exerciseIDs: [])]
        #expect(await !ProgressHarness.make(TrainingData(routines: routines)).model.hasProgress)
    }

    @Test("con ejercicios sin recorrido tampoco")
    func onlyNoTrack() async {
        var data = statsData()
        data.history = [Session(date: SyncFixtures.today.adding(days: -1), routineID: "DIA1", completed: true,
                                logs: [ExerciseLog(exerciseID: "nuevo", series: 3, targetReps: 9, actualReps: [9, 9, 9], weight: 0)])]
        #expect(await !ProgressHarness.make(data).model.hasProgress)
    }

    @Test("con algo que progresa o se estanca, sí")
    func withData() async {
        #expect(await ProgressHarness.make().model.hasProgress)
    }
}

// Propio de la app (#137).
@MainActor
@Suite("El cuerpo de Progreso")
struct ProgressBodyTests {
    /// 88 series de espalda, 40 de tríceps y 16 sin grupo, en 8 semanas: 11, 5 y 2 por semana.
    private static var data: TrainingData {
        func log(_ id: ExerciseID, _ series: Int) -> ExerciseLog {
            ExerciseLog(exerciseID: id, series: series, targetReps: 10, actualReps: [], weight: 10)
        }
        return TrainingData(
            catalog: Catalog([
                Exercise(id: "remo", name: "Remo", group: .espalda, secondaryGroups: []),
                Exercise(id: "fondos", name: "Fondos", group: .triceps, secondaryGroups: []),
                Exercise(id: "raro", name: "Raro", secondaryGroups: []),
            ]),
            routines: [Routine(id: "DIA1", name: "Día 1", exerciseIDs: ["remo", "fondos", "raro"])],
            history: [Session(date: SyncFixtures.today.adding(days: -1), routineID: "DIA1", completed: true,
                              logs: [log("remo", 88), log("fondos", 40), log("raro", 16)])]
        )
    }

    @Test("cada grupo se pinta en la escala de las barras; el que no tiene grupo, no")
    func levels() async {
        let model = await ProgressHarness.make(Self.data).model
        func level(_ perWeek: Double) -> Double { BodyMap.level(perWeek: perWeek, scale: model.scale, reference: model.referenceBand) }
        #expect(model.bodyLevels == [.espalda: level(11), .triceps: level(5)])
    }

    @Test("VoiceOver dice dónde hay más y menos trabajo, con los números de las barras")
    func description() async {
        let model = await ProgressHarness.make(Self.data).model
        #expect(model.bodyDescription == "Más trabajo: espalda, 11 series por semana. Menos: tríceps, 5")
        #expect(model.groups.map(\.perWeek) == ["11", "5", "2"])
    }

    @Test("los ejercicios sin grupo siguen en las barras, con su aviso; sin ninguno, no hay aviso")
    func withoutGroup() async {
        let model = await ProgressHarness.make(Self.data).model
        #expect(model.groups.last?.name == "Sin grupo")
        #expect(model.withoutGroupNotice == ProgressText.withoutGroup(1))
        #expect(await ProgressHarness.make().model.withoutGroupNotice == nil)
    }

    @Test("sin series en las 8 semanas no hay dibujo")
    func empty() async {
        #expect(await ProgressHarness.make(TrainingData()).model.bodyDescription == nil)
    }
}
