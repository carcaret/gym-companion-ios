import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

@MainActor
@Suite("La pantalla de un grupo")
struct GroupModelTests {
    /// Remo (espalda y, de forma indirecta, bíceps) y curl: hoy, y remo también hace una semana. El curl ya no
    /// está en ninguna rutina.
    private static var data: TrainingData {
        func log(_ id: ExerciseID, _ series: Int) -> ExerciseLog {
            ExerciseLog(exerciseID: id, series: series, targetReps: 10, actualReps: [], weight: 10)
        }
        func session(_ daysAgo: Int, _ logs: [ExerciseLog]) -> Session {
            Session(date: SyncFixtures.today.adding(days: -daysAgo), routineID: "DIA2", completed: true, logs: logs)
        }
        return TrainingData(
            catalog: Catalog([
                Exercise(id: "remo", name: "Remo", group: .espalda, secondaryGroups: [.biceps]),
                Exercise(id: "curl", name: "Curl", group: .biceps, secondaryGroups: []),
                Exercise(id: "raro", name: "Raro", secondaryGroups: []),
            ]),
            routines: [Routine(id: "DIA2", name: "Día 2", exerciseIDs: ["remo", "raro"])],
            history: [session(7, [log("remo", 20)]), session(0, [log("remo", 4), log("curl", 6), log("raro", 1)])]
        )
    }

    private func model(_ group: MuscleGroup?, _ data: TrainingData = Self.data) async -> GroupModel {
        let base = await AppHarness.start(local: data)
        return GroupModel(group: group, app: base.app, clock: base.clock)
    }

    @Test("dice el grupo y sus series por semana, las mismas que su barra de Progreso")
    func header() async {
        let base = await AppHarness.start(local: Self.data)
        let model = GroupModel(group: .biceps, app: base.app, clock: base.clock)
        #expect(model.name == "Bíceps")
        #expect(model.page.perWeek == "2,3 series por semana")
        let row = ProgressModel(app: base.app, clock: base.clock).groups.first { $0.group == .biceps }
        #expect(row?.perWeek == "2,3")
    }

    @Test("una barra por semana, con su primer día y la de ahora destacada")
    func weeks() async throws {
        let weeks = await model(.espalda).page.weeks
        #expect(weeks.bars.count == ProgressWindow.weeks)
        #expect(weeks.bars.map(\.sets) == ["0", "0", "0", "0", "0", "0", "20", "4"])
        #expect(weeks.bars.map(\.level) == [0, 0, 0, 0, 0, 0, 1, 0.2])
        #expect(weeks.referenceLevel == 0.5)
        #expect(weeks.bars.map(\.isCurrent) == Array(repeating: false, count: 7) + [true])
        let start = SyncFixtures.today.adding(days: -6)
        let last = try #require(weeks.bars.last)
        #expect(last.dateLabel == DateText.short(start))
        #expect(last.spoken == ProgressText.spokenWeek(WeekSets(start: start, sets: 4)))
    }

    @Test("con todas las semanas por debajo del mínimo, el mínimo es lo más alto")
    func lowWeeks() async {
        let weeks = await model(nil).page.weeks
        #expect(weeks.referenceLevel == 1)
        #expect(weeks.bars.last?.level == 0.1)
    }

    @Test("solo con trabajo directo, sus ejercicios sin más")
    func onlyDirect() async throws {
        let sections = await model(.espalda).page.sections
        #expect(sections.map(\.title) == ["Ejercicios"])
        #expect(sections.map(\.perWeek) == [nil])
        let row = try #require(sections.first?.exercises.first)
        #expect(row.name == "Remo")
        #expect(row.perWeek == "3")
        #expect(row.share == 1)
        #expect(row.day == .day2)
        #expect(row.spoken == "Remo, 3 series por semana")
        #expect(row.route == .exercise("remo", from: nil))
    }

    @Test("lo directo y lo indirecto, cada uno con lo que suma y en la misma escala")
    func directAndIndirect() async {
        let sections = await model(.biceps).page.sections
        #expect(sections.map(\.title) == ["Directo", "Indirecto"])
        #expect(sections.map(\.perWeek) == ["0,8", "1,5"])
        let rows = sections.flatMap(\.exercises)
        #expect(rows.map(\.name) == ["Curl", "Remo"])
        #expect(rows.map(\.share) == [0.5, 1])
        #expect(rows.map(\.isIndirect) == [false, true])
        #expect(rows.map(\.day) == [nil, .day2])
    }

    @Test("un grupo que solo recibe trabajo indirecto lo dice")
    func onlyIndirect() async {
        var data = Self.data
        data.history.removeLast()
        #expect(await model(.biceps, data).page.sections.map(\.title) == ["Indirecto"])
    }

    @Test("los ejercicios sin grupo también tienen la suya")
    func withoutGroup() async {
        let model = await model(nil)
        #expect(model.name == "Sin grupo")
        #expect(model.page.sections.flatMap(\.exercises).map(\.name) == ["Raro"])
    }

    @Test("un ejercicio sin series no llena su barra")
    func noSets() async {
        var data = Self.data
        data.history = [Session(date: SyncFixtures.today, routineID: "DIA2", completed: true,
                                logs: [ExerciseLog(exerciseID: "raro", series: 0, targetReps: 10, actualReps: [], weight: 0)])]
        #expect(await model(nil, data).page.sections.flatMap(\.exercises).map(\.share) == [0])
    }

    @Test("sin series en las 8 semanas no hay ejercicios")
    func empty() async {
        let page = await model(.pecho).page
        #expect(page.perWeek == "0 series por semana")
        #expect(page.sections.isEmpty)
    }
}
