import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

/// El calendario del Historial (#136). Hoy es el domingo 25/10/2026.
@MainActor
@Suite("Historial: calendario")
struct HistoryCalendarTests {
    private func make(_ sessions: [Session]) async -> HistoryModel {
        await harness(sessions).model
    }

    private func harness(_ sessions: [Session]) async -> HistoryHarness {
        await HistoryHarness.make(TrainingData(
            catalog: Catalog([Exercise(id: "press_banca", name: "Press Banca")]),
            routines: [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca"]),
                       Routine(id: "DIA2", name: "Full Body - Día 2"), Routine(id: "DIA3", name: "Full Body - Día 3")],
            history: sessions
        ))
    }

    private func done(_ iso: String, _ routine: RoutineID = "DIA1", weight: Double = 60) -> Session {
        Session(date: SyncFixtures.day(iso), routineID: routine, completed: true, logs: [SyncFixtures.pressLog(weight: weight)])
    }

    private func month(_ iso: String) -> YearMonth { YearMonth(of: SyncFixtures.day(iso)) }

    private func trained(_ model: HistoryModel) -> [HistoryModel.DayCell] {
        model.calendarWeeks.joined().compactMap(\.self).filter(\.isTrained)
    }

    @Test("las dos cifras: las semanas seguidas y los entrenos de este año")
    func figures() async {
        let model = await make([done("2025-12-30"), done("2026-10-13"), done("2026-10-20"), done("2026-10-23", "DIA2")])
        #expect(model.weekStreak.value == "2")
        #expect(model.weekStreak.label == "semanas seguidas")
        #expect(model.weekStreak.phrase == "2 semanas seguidas")
        #expect(model.yearWorkouts.value == "3")
        #expect(model.yearWorkouts.phrase == "3 entrenos en 2026")
    }

    @Test("arranca en el mes de hoy, con cada día entrenado del color de su rutina y hoy marcado")
    func currentMonth() async throws {
        let model = await make([done("2026-09-30"), done("2026-10-05"), done("2026-10-07", "DIA2"), done("2026-10-09", "VIEJA")])
        #expect(model.calendarSpan == .month)
        #expect(model.calendarTitle == "Octubre de 2026")
        #expect(model.calendarWorkouts == "3 entrenos")
        #expect(trained(model).map(\.number) == ["5", "7", "9"])
        #expect(trained(model).map(\.tint) == [.day1, .day2, nil], "La que ya no existe, sin color")
        #expect(trained(model).first?.trainedLabel == "5 de octubre, Día 1")
        let days = model.calendarWeeks.joined().compactMap(\.self)
        let today = try #require(days.first { $0.isToday })
        #expect(today.number == "25")
        #expect(!today.isTrained)
    }

    @Test("la leyenda, solo las rutinas de ahora")
    func legend() async {
        let model = await make([done("2026-10-09", "VIEJA")])
        #expect(model.legend.map(\.name) == ["Día 1", "Día 2", "Día 3"])
        #expect(model.legend.map(\.tint) == [.day1, .day2, .day3])
    }

    @Test("se pasa de mes entre el del primer entreno y el de hoy")
    func months() async {
        let model = await make([done("2026-08-31"), done("2026-10-05")])
        #expect(!model.canShowNext)
        model.showNext()
        #expect(model.calendarTitle == "Octubre de 2026")
        model.showPrevious()
        model.showPrevious()
        #expect(model.calendarTitle == "Agosto de 2026")
        #expect(trained(model).map(\.number) == ["31"])
        #expect(!model.canShowPrevious)
        model.showPrevious()
        #expect(model.calendarTitle == "Agosto de 2026")
        model.showNext()
        #expect(model.calendarTitle == "Septiembre de 2026")
    }

    @Test("y de año, también si el primero no tiene ese mes")
    func years() async {
        let model = await make([done("2024-12-20"), done("2025-03-04"), done("2026-10-05")])
        model.calendarSpan = .year
        #expect(model.calendarTitle == "2026")
        #expect(!model.canShowNext)
        model.showPrevious()
        #expect(model.calendarTitle == "2025")
        #expect(model.calendarWorkouts == "1 entreno")
        model.showPrevious()
        #expect(model.calendarTitle == "2024")
        #expect(!model.canShowPrevious)
        model.showNext()
        model.showNext()
        #expect(model.calendarTitle == "2026")
    }

    @Test("el año, resumido por meses; se tocan los que hay entre el primer entreno y hoy")
    func yearMonths() async {
        let model = await make([done("2026-03-04"), done("2026-03-06"), done("2026-10-05")])
        model.calendarSpan = .year
        #expect(model.calendarWeeks.count == 53)
        let months = model.yearMonths
        #expect(months.count == 12)
        #expect(months[2].title == "mar")
        #expect(months[2].count == "2")
        #expect(months[2].label == "Marzo, 2 entrenos")
        #expect(months.filter(\.isAvailable).map(\.month.month) == Array(3...10))
    }

    @Test("tocar un mes del año pasa a él")
    func showMonth() async {
        let model = await make([done("2026-03-04"), done("2026-10-05")])
        model.calendarSpan = .year
        model.showMonth(month("2026-11-01"))
        #expect(model.calendarSpan == .year, "Aún no ha llegado")
        model.showMonth(month("2026-03-01"))
        #expect(model.calendarSpan == .month)
        #expect(model.calendarTitle == "Marzo de 2026")
    }

    @Test("al volver a abrir la app, Mes o Año como se dejó, sin pisar lo elegido después")
    func restoreSpan() async {
        let model = await make([done("2026-10-05")])
        model.restoreCalendarSpan(nil)
        model.restoreCalendarSpan("otro")
        #expect(model.calendarSpan == .month)
        model.restoreCalendarSpan("year")
        #expect(model.calendarSpan == .year)
        model.calendarSpan = .month
        model.restoreCalendarSpan("year")
        #expect(model.calendarSpan == .month)
    }

    @Test("tocar un día abre su sesión, y al volver el calendario sigue en su mes")
    func openDay() async throws {
        let model = await make([done("2026-09-30", "DIA2"), done("2026-10-05")])
        model.showPrevious()
        try model.open(#require(trained(model).first).date)
        #expect(model.detailTitle == "Full Body - Día 2")
        model.back()
        #expect(model.calendarTitle == "Septiembre de 2026")
    }

    // Desde la ficha de un ejercicio.
    @Test("se abre cualquier sesión, aunque el calendario esté en otro mes")
    func openFromElsewhere() async {
        let model = await make([done("2026-08-03", "DIA3"), done("2026-10-05")])
        model.open(SyncFixtures.day("2026-08-03"))
        #expect(model.detailTitle == "Full Body - Día 3")
        #expect(model.cards.count == 1)
    }

    @Test("al borrar una sesión, el calendario, las cifras y los récords se ponen al día")
    func delete() async throws {
        let model = await make([done("2026-08-03", weight: 50), done("2026-10-14", weight: 60), done("2026-10-21", weight: 62.5)])
        model.showPrevious()
        model.showPrevious()
        #expect(model.calendarTitle == "Agosto de 2026")
        for day in ["2026-08-03", "2026-10-21"] {
            await model.requestDelete(SyncFixtures.day(day))
            try await model.confirmDelete(#require(model.deletePrompt))
        }
        #expect(model.calendarTitle == "Octubre de 2026", "Ya no hay nada en agosto")
        #expect(trained(model).map(\.number) == ["14"])
        #expect(model.weekStreak.value == "1")
        #expect(model.yearWorkouts.value == "1")
        #expect(model.rows.map(\.records) == [nil], "La primera vez no es un récord")
        #expect(!model.canShowPrevious)
    }
}

@MainActor
@Suite("Historial: récords y meses de la lista")
struct HistoryRowRecordsTests {
    private static func session(_ iso: String, _ weights: [ExerciseID: Double], completed: Bool = true) -> Session {
        Session(date: SyncFixtures.day(iso), routineID: "DIA1", completed: completed, logs: weights.sorted { $0.key < $1.key }.map {
            ExerciseLog(exerciseID: $0.key, series: 3, targetReps: 10, actualReps: [10, 10, 10], weight: $0.value)
        })
    }

    @Test("cada sesión dice cuántos récords tuvo, con la regla nueva")
    func records() async {
        let history = await HistoryHarness.make(TrainingData(history: [
            Self.session("2026-10-05", ["press": 60, "curl": 12]),
            Self.session("2026-10-07", ["press": 62.5, "curl": 14]),
            Self.session("2026-10-09", ["press": 65, "curl": 14]),
        ]))
        #expect(history.model.rows.map(\.records) == ["1 récord", "2 récords", nil])
    }

    @Test("cada mes dice sus entrenos, sin contar el que está sin terminar")
    func monthCount() async {
        let history = await HistoryHarness.make(TrainingData(history: [
            Self.session("2026-09-30", ["press": 60]), Self.session("2026-10-05", ["press": 60]),
            Self.session("2026-10-07", ["press": 60]), Self.session("2026-10-25", ["press": 60], completed: false),
        ]))
        #expect(history.model.sections.map(\.workouts) == ["2 entrenos", "1 entreno"])
    }

    @Test("el detalle lleva el día, el color y los récords de su fila")
    func detail() async {
        let history = await HistoryHarness.make(TrainingData(history: [
            Self.session("2026-10-05", ["press": 60]), Self.session("2026-10-22", ["press": 65]),
        ]))
        #expect(history.model.detailRow == nil)
        history.model.open(SyncFixtures.day("2026-10-22"))
        #expect(history.model.detailRow == history.model.rows[0])
        #expect(history.model.detailRow?.records == "1 récord")
        #expect(history.model.detailSubtitle == "jue, 22 oct 2026 · Hace 3 días")
    }
}
