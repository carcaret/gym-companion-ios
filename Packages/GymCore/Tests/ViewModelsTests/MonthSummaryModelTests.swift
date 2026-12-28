import Domain
import GymCoreTesting
import Testing
import ViewModels

/// El resumen del mes: el mes que se mira (#133), la pantalla y la tarjeta (#139). Hoy es 25 de octubre.
@MainActor
@Suite("Resumen del mes en pantalla")
struct MonthSummaryModelTests {
    private func model(_ history: [Session], month: String? = nil) async -> MonthSummaryModel {
        let catalog = Catalog([Exercise(id: "press_banca", name: "Press Banca", group: .pecho), Exercise(id: "curl", name: "Curl", group: .biceps)])
        let base = await AppHarness.start(local: TrainingData(catalog: catalog, routines: SyncFixtures.base.routines, history: history))
        return MonthSummaryModel(month: month.map(Self.month), app: base.app, clock: base.clock)
    }

    private func model(_ dates: [String], month: String? = nil) async -> MonthSummaryModel {
        await model(dates.map { done($0) }, month: month)
    }

    private func done(_ date: String, _ logs: ExerciseLog...) -> Session {
        Session(date: SyncFixtures.day(date), routineID: "DIA1", completed: true, logs: logs.isEmpty ? [SyncFixtures.pressLog()] : logs)
    }

    private static func month(_ yearMonth: String) -> YearMonth { YearMonth(of: SyncFixtures.day(yearMonth + "-01")) }

    // MARK: - Qué mes

    @Test("sin elegir mes, el que está en curso")
    func currentMonth() async {
        let model = await model(["2026-09-10", "2026-10-02", "2026-10-05"])
        #expect(model.month == Self.month("2026-10"))
        #expect(model.page.title == "Octubre de 2026")
        #expect(model.page.workouts == "2 entrenos, 1 más que a estas alturas de septiembre")
    }

    @Test("sin entrenos aún en el mes, el anterior")
    func previousMonth() async {
        let model = await model(["2026-09-10"])
        #expect(model.page.title == "Septiembre de 2026")
        #expect(model.page.workouts == "1 entreno")
    }

    @Test("sin entrenos en ninguno de los dos, el que está en curso")
    func emptyMonths() async {
        #expect(await model(["2026-01-10"]).page.title == "Octubre de 2026")
    }

    @Test("un mes concreto")
    func chosenMonth() async {
        #expect(await model(["2026-10-02"], month: "2026-08").page.title == "Agosto de 2026")
    }

    // MARK: - Pasar de mes

    @Test("se pasa de mes entre el primero con entrenos y el de hoy, también por los vacíos")
    func steps() async {
        let model = await model(["2026-08-10", "2026-10-02"])
        #expect(!model.canShowNext)
        model.showNext()
        #expect(model.month == Self.month("2026-10"))
        model.showPrevious()
        #expect(model.month == Self.month("2026-09"))
        #expect(model.canShowNext)
        model.showPrevious()
        #expect(model.month == Self.month("2026-08"))
        #expect(!model.canShowPrevious)
        model.showPrevious()
        #expect(model.month == Self.month("2026-08"))
        model.showNext()
        #expect(model.month == Self.month("2026-09"))
    }

    // MARK: - La pantalla

    @Test("el mes en curso se compara con el mismo tramo del anterior")
    func sameStretch() async {
        let model = await model(["2026-09-01", "2026-09-28", "2026-09-30", "2026-10-02"])
        #expect(model.page.workouts == "1 entreno, igual que a estas alturas de septiembre")
    }

    @Test("enero se compara con diciembre del año anterior")
    func january() async {
        let model = await model(["2025-12-10", "2026-01-10", "2026-01-12"], month: "2026-01")
        #expect(model.page.title == "Enero de 2026")
        #expect(model.page.workouts == "2 entrenos, 1 más que en diciembre")
        model.showPrevious()
        #expect(model.page.title == "Diciembre de 2025")
    }

    @Test("un mes lleno: las subidas de peso, los récords de reps y la racha")
    func fullMonth() async {
        let model = await model([
            done("2026-08-31", SyncFixtures.pressLog([10, 10, 8], weight: 57.5)),
            done("2026-09-16", SyncFixtures.pressLog([10, 10, 9], weight: 57.5)),
            done("2026-09-23", SyncFixtures.pressLog([8, 8, 8], weight: 60)),
        ], month: "2026-09")
        let page = model.page
        #expect(!page.isEmpty)
        #expect(page.increases == [.init(exerciseID: "press_banca", name: "Press Banca", weights: "57,5 → 60 kg",
                                         spoken: "Press Banca, de 57,5 a 60 kilos")])
        #expect(page.increasesCount == "1 ejercicio")
        #expect(page.figures.map(\.phrase) == ["1 récord de reps", "2 semanas seguidas al acabar el mes"])
        #expect(page.figures.map(\.value) == ["1", "2"])
    }

    @Test("lo que no hay no sale: ni 0 récords ni 0 subidas")
    func withoutHighlights() async {
        let page = await model(["2026-10-20"]).page
        #expect(page.increases.isEmpty)
        #expect(page.figures.map(\.phrase) == ["1 semana seguida"])
    }

    @Test("un mes vacío lo dice, sin cuerpo ni cifras")
    func emptyMonth() async {
        let page = await model(["2026-07-10", "2026-10-02"], month: "2026-08").page
        #expect(page.isEmpty)
        #expect(page.workouts == "Sin entrenos")
        #expect(page.increases.isEmpty)
        #expect(page.figures.isEmpty)
        #expect(page.bodyLevels.isEmpty)
        #expect(page.bodyDescription == nil)
    }

    @Test("el cuerpo, con las series por semana del mes en la escala de Progreso")
    func body() async throws {
        let curl = ExerciseLog(exerciseID: "curl", series: 3, targetReps: 10, actualReps: [10, 10, 10], weight: 12)
        // 28 días, cuatro semanas: 12 series de pecho por semana y 0,75 de bíceps.
        let press = ExerciseLog(exerciseID: "press_banca", series: 6, targetReps: 10, actualReps: Array(repeating: 10, count: 6), weight: 60)
        let page = await model((1...8).map { done("2026-02-0\($0)", press) } + [done("2026-02-10", curl)], month: "2026-02").page
        let chest = try #require(page.bodyLevels[.pecho])
        let biceps = try #require(page.bodyLevels[.biceps])
        #expect(abs(chest - (0.6 + 0.4 * 12 / 25)) < 0.0001)
        #expect(biceps < chest)
        #expect(page.bodyDescription == "Más trabajo: pecho, 12 series por semana. Menos: bíceps, 0,8")
    }

    // MARK: - La tarjeta

    @Test("la tarjeta dice lo mejor del mes o, si no hay nada, sus entrenos")
    func card() async {
        let best = await model([
            done("2026-09-07", SyncFixtures.pressLog(weight: 57.5)), done("2026-10-05", SyncFixtures.pressLog(weight: 60)),
        ])
        #expect(best.cardTitle == "Tu octubre")
        #expect(best.cardDetail == "1 subida de peso")
        #expect(await model(["2026-10-02", "2026-10-05"]).cardDetail == "2 entrenos")
        #expect(await model([String]()).cardDetail == "Sin entrenos")
    }

    @Test("los primeros días, sin entrenos aún, la tarjeta es la del mes anterior")
    func cardOfPreviousMonth() async {
        let model = await model(["2026-09-10"])
        #expect(model.cardTitle == "Tu septiembre")
        #expect(model.cardDetail == "1 entreno")
    }
}
