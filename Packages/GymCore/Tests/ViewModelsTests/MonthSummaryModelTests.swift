import Domain
import GymCoreTesting
import Testing
import ViewModels

/// El resumen del mes (#133, el mes que se mira; la pantalla y la tarjeta son de #139).
@MainActor
@Suite("Resumen del mes en pantalla")
struct MonthSummaryModelTests {
    private func model(_ dates: [String], month: YearMonth? = nil) async -> MonthSummaryModel {
        let history = dates.map { Session(date: SyncFixtures.day($0), routineID: "DIA1", completed: true, logs: [SyncFixtures.pressLog()]) }
        let base = await AppHarness.start(local: TrainingData(catalog: SyncFixtures.base.catalog, routines: SyncFixtures.base.routines, history: history))
        return MonthSummaryModel(month: month, app: base.app, clock: base.clock)
    }

    @Test("sin elegir mes, el que está en curso")
    func currentMonth() async {
        let model = await model(["2026-09-10", "2026-10-02", "2026-10-05"])
        #expect(model.month == YearMonth(of: SyncFixtures.day("2026-10-01")))
        #expect(model.title == "Octubre de 2026")
        #expect(model.workouts == "2 entrenos")
    }

    @Test("sin entrenos aún en el mes, el anterior")
    func previousMonth() async {
        let model = await model(["2026-09-10"])
        #expect(model.title == "Septiembre de 2026")
        #expect(model.workouts == "1 entreno")
    }

    @Test("sin entrenos en ninguno de los dos, el que está en curso")
    func emptyMonths() async {
        #expect(await model(["2026-01-10"]).title == "Octubre de 2026")
    }

    @Test("un mes concreto")
    func chosenMonth() async {
        #expect(await model(["2026-10-02"], month: YearMonth(of: SyncFixtures.day("2026-08-01"))).title == "Agosto de 2026")
    }
}
