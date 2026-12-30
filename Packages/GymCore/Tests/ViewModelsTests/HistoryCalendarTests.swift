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

    private func trained(_ model: HistoryModel) -> [TrainingCalendarModel.DayCell] {
        model.calendar.weeks.joined().compactMap(\.self).filter(\.isTrained)
    }

    @Test("las dos cifras: las semanas seguidas y los entrenos de este año")
    func figures() async {
        let model = await make([done("2025-12-30"), done("2026-10-13"), done("2026-10-20"), done("2026-10-23", "DIA2")])
        #expect(model.calendar.weekStreak.value == "2")
        #expect(model.calendar.weekStreak.label == "semanas seguidas")
        #expect(model.calendar.weekStreak.phrase == "2 semanas seguidas")
        #expect(model.calendar.yearWorkouts.value == "3")
        #expect(model.calendar.yearWorkouts.phrase == "3 entrenos en 2026")
    }

    @Test("arranca en el mes de hoy, con cada día entrenado del color de su rutina y hoy marcado")
    func currentMonth() async throws {
        let model = await make([done("2026-09-30"), done("2026-10-05"), done("2026-10-07", "DIA2"), done("2026-10-09", "VIEJA")])
        #expect(model.calendar.span == .month)
        #expect(model.calendar.title == "Octubre de 2026")
        #expect(model.calendar.workouts == "3 entrenos")
        #expect(trained(model).map(\.number) == ["5", "7", "9"])
        #expect(trained(model).map(\.tint) == [.day1, .day2, nil], "La que ya no existe, sin color")
        #expect(trained(model).first?.trainedLabel == "5 de octubre, Día 1")
        let days = model.calendar.weeks.joined().compactMap(\.self)
        let today = try #require(days.first { $0.isToday })
        #expect(today.number == "25")
        #expect(!today.isTrained)
    }

    @Test("la leyenda, solo las rutinas de ahora")
    func legend() async {
        let model = await make([done("2026-10-09", "VIEJA")])
        #expect(model.calendar.legend.map(\.name) == ["Día 1", "Día 2", "Día 3"])
        #expect(model.calendar.legend.map(\.tint) == [.day1, .day2, .day3])
    }

    @Test("se pasa de mes entre el del primer entreno y el de hoy")
    func months() async {
        let model = await make([done("2026-08-31"), done("2026-10-05")])
        #expect(!model.calendar.canShowNext)
        model.calendar.showNext()
        #expect(model.calendar.title == "Octubre de 2026")
        model.calendar.showPrevious()
        model.calendar.showPrevious()
        #expect(model.calendar.title == "Agosto de 2026")
        #expect(trained(model).map(\.number) == ["31"])
        #expect(!model.calendar.canShowPrevious)
        model.calendar.showPrevious()
        #expect(model.calendar.title == "Agosto de 2026")
        model.calendar.showNext()
        #expect(model.calendar.title == "Septiembre de 2026")
    }

    @Test("y de año, también si el primero no tiene ese mes")
    func years() async {
        let model = await make([done("2024-12-20"), done("2025-03-04"), done("2026-10-05")])
        model.calendar.span = .year
        #expect(model.calendar.title == "2026")
        #expect(!model.calendar.canShowNext)
        model.calendar.showPrevious()
        #expect(model.calendar.title == "2025")
        #expect(model.calendar.workouts == "1 entreno")
        model.calendar.showPrevious()
        #expect(model.calendar.title == "2024")
        #expect(!model.calendar.canShowPrevious)
        model.calendar.showNext()
        model.calendar.showNext()
        #expect(model.calendar.title == "2026")
    }

    @Test("el año, resumido por meses; se tocan los que hay entre el primer entreno y hoy")
    func yearMonths() async {
        let model = await make([done("2026-03-04"), done("2026-03-06"), done("2026-10-05")])
        model.calendar.span = .year
        #expect(model.calendar.weeks.count == 53)
        let months = model.calendar.yearMonths
        #expect(months.count == 12)
        #expect(months[2].title == "mar")
        #expect(months[2].count == "2")
        #expect(months[2].label == "Marzo, 2 entrenos")
        #expect(months.filter(\.isAvailable).map(\.month.month) == Array(3...10))
    }

    @Test("tocar un mes del año pasa a él")
    func showMonth() async {
        let model = await make([done("2026-03-04"), done("2026-10-05")])
        model.calendar.span = .year
        model.calendar.showMonth(month("2026-11-01"))
        #expect(model.calendar.span == .year, "Aún no ha llegado")
        model.calendar.showMonth(month("2026-03-01"))
        #expect(model.calendar.span == .month)
        #expect(model.calendar.title == "Marzo de 2026")
    }

    @Test("al volver a abrir la app, Mes o Año como se dejó, sin pisar lo elegido después")
    func restoreSpan() async {
        let model = await make([done("2026-10-05")])
        model.calendar.restoreSpan(nil)
        model.calendar.restoreSpan("otro")
        #expect(model.calendar.span == .month)
        model.calendar.restoreSpan("year")
        #expect(model.calendar.span == .year)
        model.calendar.span = .month
        model.calendar.restoreSpan("year")
        #expect(model.calendar.span == .month)
    }

    @Test("tocar un día abre su sesión, y al volver el calendario sigue en su mes")
    func openDay() async throws {
        let model = await make([done("2026-09-30", "DIA2"), done("2026-10-05")])
        model.calendar.showPrevious()
        try model.open(#require(trained(model).first).date)
        #expect(model.detailTitle == "Día 2")
        model.back()
        #expect(model.calendar.title == "Septiembre de 2026")
    }

    // Desde la ficha de un ejercicio.
    @Test("se abre cualquier sesión, aunque el calendario esté en otro mes")
    func openFromElsewhere() async {
        let model = await make([done("2026-08-03", "DIA3"), done("2026-10-05")])
        model.open(SyncFixtures.day("2026-08-03"))
        #expect(model.detailTitle == "Día 3")
        #expect(model.cards.count == 1)
    }

    @Test("al borrar una sesión, el calendario, las cifras y los récords se ponen al día")
    func delete() async throws {
        let model = await make([done("2026-08-03", weight: 50), done("2026-10-14", weight: 60), done("2026-10-21", weight: 62.5)])
        model.calendar.showPrevious()
        model.calendar.showPrevious()
        #expect(model.calendar.title == "Agosto de 2026")
        for day in ["2026-08-03", "2026-10-21"] {
            await model.requestDelete(SyncFixtures.day(day))
            try await model.confirmDelete(#require(model.deletePrompt))
        }
        #expect(model.calendar.title == "Octubre de 2026", "Ya no hay nada en agosto")
        #expect(trained(model).map(\.number) == ["14"])
        #expect(model.calendar.weekStreak.value == "1")
        #expect(model.calendar.yearWorkouts.value == "1")
        #expect(model.rows.map(\.records) == [nil], "La primera vez no es un récord")
        #expect(!model.calendar.canShowPrevious)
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

    @Test("el detalle lleva el día y el color de su fila")
    func detail() async {
        let history = await HistoryHarness.make(TrainingData(history: [
            Self.session("2026-10-05", ["press": 60]), Self.session("2026-10-22", ["press": 65]),
        ]))
        #expect(history.model.detailRow == nil)
        history.model.open(SyncFixtures.day("2026-10-22"))
        #expect(history.model.detailRow == history.model.rows[0])
        #expect(history.model.detailSubtitle == "jue, 22 oct 2026 · Hace 3 días")
    }

    @Test("en el detalle, cada ejercicio dice si fue récord, y al editarlo no")
    func detailRecords() async {
        let history = await HistoryHarness.make(TrainingData(history: [
            Self.session("2026-10-05", ["press": 60, "curl": 12]), Self.session("2026-10-07", ["press": 62.5, "curl": 12]),
            // Lo que se bate después no le quita el suyo.
            Self.session("2026-10-09", ["press": 65, "curl": 14]),
        ]))
        history.model.open(SyncFixtures.day("2026-10-07"))
        #expect(history.model.cards.map(\.exerciseID) == ["curl", "press"])
        #expect(history.model.cards.map(\.hasRecord) == [false, true])
        history.model.startEditing()
        #expect(history.model.editorCards.map(\.hasRecord) == [false, false])
        history.model.open(SyncFixtures.day("2026-10-05"))
        #expect(history.model.cards.map(\.hasRecord) == [false, false], "La primera vez no es un récord")
    }
}
