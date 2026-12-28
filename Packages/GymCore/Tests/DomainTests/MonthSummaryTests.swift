import Domain
import Testing

@Suite("Resumen del mes")
struct MonthSummaryTests {
    private let december = YearMonth(of: "2026-12-01")
    private let catalogue = Catalog([exercise("press", "Press", .pecho, secondary: [.triceps]), exercise("curl", "Curl", .biceps, secondary: [])])

    private func done(_ date: LocalDate, _ weight: Double = 50, _ reps: [Int?] = [10, 10, 10], _ id: ExerciseID = "press") -> Session {
        makeSession(date, completed: true, logs: [makeLog(id, weight: weight, series: reps.count, actual: reps)])
    }

    private func summary(_ history: [Session], _ month: YearMonth? = nil, today: LocalDate = "2027-01-20") -> MonthSummary {
        TrainingData(catalog: catalogue, history: history).monthSummary(month ?? december, today: today)
    }

    @Test("de qué mes se habla: el de hoy, o el anterior si aún no tiene entrenos")
    func summaryMonth() {
        func month(_ history: [Session], _ today: LocalDate) -> YearMonth { TrainingData(history: history).summaryMonth(on: today) }
        #expect(month([done("2026-11-28"), done("2026-12-01")], "2026-12-02") == december)
        #expect(month([done("2026-11-28")], "2026-12-02") == december.adding(months: -1))
        #expect(month([done("2026-12-28")], "2027-01-02") == december)
        #expect(month([done("2026-08-28")], "2026-12-02") == december)
        // Uno en curso aún no cuenta.
        #expect(month([done("2026-11-28"), makeSession("2026-12-02")], "2026-12-02") == december.adding(months: -1))
    }

    @Test("los entrenos del mes y la diferencia con el anterior")
    func workouts() {
        let result = summary([done("2026-11-02"), done("2026-12-01"), done("2026-12-31"), done("2027-01-01"), makeSession("2026-12-05")])
        #expect(result.month == december)
        #expect(result.workouts == 2)
        #expect(result.previousWorkouts == 1)
        #expect(result.workoutsDifference == 1)
    }

    @Test("el mes en curso se compara con el mismo tramo del anterior")
    func currentMonth() {
        let history = [done("2026-11-02"), done("2026-11-05"), done("2026-11-06"), done("2026-11-30"), done("2026-12-03")]
        #expect(summary(history, today: "2026-12-05").previousWorkouts == 2)
        #expect(summary(history, today: "2026-12-05").workoutsDifference == -1)
        #expect(summary(history, today: "2026-12-05").isInProgress)
        #expect(!summary(history, today: "2026-12-31").isInProgress)
        // El último día ya es el mes entero.
        #expect(summary(history, today: "2026-12-31").previousWorkouts == 4)
    }

    @Test("si el mes anterior es más corto, su tramo llega hasta su último día")
    func shorterPreviousMonth() {
        let history = [done("2027-02-28"), done("2027-03-29")]
        #expect(summary(history, YearMonth(of: "2027-03-01"), today: "2027-03-30").previousWorkouts == 1)
    }

    @Test("enero se compara con diciembre del año anterior")
    func january() {
        #expect(summary([done("2026-12-10"), done("2027-01-04")], YearMonth(of: "2027-01-01"), today: "2027-02-01").previousWorkouts == 1)
    }

    @Test("el primer mes no se compara; con historial antes y el anterior vacío, sí")
    func firstMonth() {
        #expect(summary([done("2026-12-10")]).previousWorkouts == nil)
        #expect(summary([done("2026-12-10")]).workoutsDifference == nil)
        #expect(summary([done("2026-10-10"), done("2026-12-10")]).workoutsDifference == 1)
    }

    @Test("un mes vacío")
    func emptyMonth() {
        let result = summary([done("2026-10-10")])
        #expect(result.workouts == 0)
        #expect(result.groupSets.isEmpty)
        #expect(result.weightIncreases.isEmpty)
        #expect(result.repRecords.isEmpty)
        #expect(result.weekStreak == 0)
    }

    @Test("las series por grupo, solo las del mes y con las indirectas")
    func groups() throws {
        let result = summary([done("2026-11-30"), done("2026-12-01"), done("2026-12-31"), done("2026-12-10", 12, [10, 10], "curl")])
        #expect(result.groupSets.map(\.group) == [.pecho, .triceps, .biceps])
        #expect(result.groupSets.map(\.totalSets) == [6, 3, 2])
        let chest = try #require(result.groupSets.first)
        #expect(isClose(chest.setsPerWeek, 6 / (31.0 / 7)))
    }

    @Test("las series por semana, entre las semanas que han pasado; la primera cuenta entera")
    func weeks() throws {
        func perWeek(_ today: LocalDate) throws -> Double { try #require(summary([done("2026-12-01")], today: today).groupSets.first).setsPerWeek }
        #expect(isClose(try perWeek("2026-12-14"), 1.5))
        // El día 1, tres series son tres por semana y no veintiuna.
        #expect(isClose(try perWeek("2026-12-01"), 3))
        #expect(isClose(summary([done("2026-12-01")]).weeks, 31.0 / 7))
    }

    @Test("lo que ha subido de peso: el de la última vez antes del mes y el último del mes")
    func weightIncreases() {
        let result = summary([
            done("2026-11-05", 45), done("2026-11-28", 50), done("2026-12-02", 52.5), done("2026-12-20", 55),
            done("2026-12-03", 12, [10], "curl"), done("2026-12-21", 12, [12], "curl"),
        ])
        #expect(result.weightIncreases == [WeightIncrease(exerciseID: "press", from: 50, to: 55)])
    }

    @Test("un ejercicio nuevo cuenta desde su primera vez en el mes")
    func newExercise() {
        #expect(summary([done("2026-12-02", 50), done("2026-12-20", 55)]).weightIncreases == [WeightIncrease(exerciseID: "press", from: 50, to: 55)])
        #expect(summary([done("2026-12-02", 50)]).weightIncreases.isEmpty)
    }

    @Test("el que sube y vuelve a bajar no ha subido")
    func upAndDown() {
        #expect(summary([done("2026-11-28", 50), done("2026-12-02", 55), done("2026-12-20", 50)]).weightIncreases.isEmpty)
        #expect(summary([done("2026-11-28", 50), done("2026-12-02", 60), done("2026-12-20", 55)]).weightIncreases
            == [WeightIncrease(exerciseID: "press", from: 50, to: 55)])
    }

    @Test("ni lo saltado ni lo que no tiene reps sube de peso")
    func ignoredIncreases() {
        let skipped = makeSession("2026-12-20", completed: true, logs: [makeLog("press", weight: 70, actual: [10, 10, 10], skipped: true)])
        #expect(summary([done("2026-12-02", 50), skipped, done("2026-12-22", 70, [nil])]).weightIncreases.isEmpty)
    }

    @Test("las subidas, por nombre")
    func increasesOrder() {
        let result = summary([
            done("2026-11-05", 50), done("2026-11-06", 10, [10], "curl"), done("2026-12-02", 55), done("2026-12-03", 12, [10], "curl"),
        ])
        #expect(result.weightIncreases.map(\.exerciseID) == ["curl", "press"])
    }

    @Test("los récords de reps del mes, contando todo el historial de antes; los de peso van en las subidas")
    func repRecords() {
        let result = summary([
            done("2026-11-05", 50, [10, 10]), done("2026-11-12", 50, [11, 10]), done("2026-12-02", 50, [11, 10]),
            done("2026-12-09", 50, [11, 11]), done("2026-12-16", 55, [8, 8]), done("2026-12-23", 55, [9, 8]),
        ])
        #expect(result.repRecords.map(\.date) == ["2026-12-09", "2026-12-23"])
    }

    @Test("la racha, la que había al acabar el mes o la de hoy")
    func streak() {
        let history = [done("2026-12-15"), done("2026-12-22"), done("2026-12-29"), done("2027-01-05")]
        #expect(summary(history).weekStreak == 3)
        #expect(summary(history, today: "2026-12-23").weekStreak == 2)
    }
}
