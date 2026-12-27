import Domain
import Testing

private func done(_ date: LocalDate, _ routine: RoutineID = .day1) -> Session {
    makeSession(date, routine: routine, completed: true)
}

@Suite("Semanas seguidas")
struct WeekStreakTests {
    @Test("sin historial, ninguna")
    func empty() { #expect([Session]().weekStreak(today: "2026-12-14") == 0) }

    // El 14/12/2026 es lunes.
    @Test("la semana en curso suma si ya hay un entreno y, si no, no rompe la racha")
    func currentWeek() {
        let before = [done("2026-12-13"), done("2026-12-02")]
        #expect(before.weekStreak(today: "2026-12-14") == 2)
        #expect((before + [done("2026-12-14")]).weekStreak(today: "2026-12-14") == 3)
    }

    @Test("varios entrenos en una semana son una semana")
    func sameWeek() {
        #expect([done("2026-12-07"), done("2026-12-09"), done("2026-12-13")].weekStreak(today: "2026-12-13") == 1)
    }

    @Test("una semana sin entrenar la corta")
    func gap() {
        #expect([done("2026-12-08"), done("2026-11-24"), done("2026-11-17")].weekStreak(today: "2026-12-10") == 1)
        #expect([done("2026-11-24")].weekStreak(today: "2026-12-10") == 0)
    }

    @Test("sigue al cambiar de año")
    func newYear() {
        #expect([done("2026-12-22"), done("2026-12-29"), done("2027-01-05")].weekStreak(today: "2027-01-06") == 3)
    }

    @Test("un entreno sin terminar y los de después del día no cuentan")
    func ignored() {
        #expect([makeSession("2026-12-09")].weekStreak(today: "2026-12-10") == 0)
        #expect([done("2026-12-02"), done("2026-12-16")].weekStreak(today: "2026-12-10") == 1)
    }
}

@Suite("Entrenos en el año")
struct YearWorkoutsTests {
    @Test("los terminados del año natural")
    func count() {
        let history = [done("2025-12-31"), done("2026-01-01"), done("2026-12-31"), done("2027-01-01"), makeSession("2026-06-01")]
        #expect(history.workoutCount(inYear: 2026) == 2)
        #expect(history.workoutCount(inYear: 2024) == 0)
    }
}

@Suite("Calendario")
struct TrainingCalendarTests {
    @Test("un mes, por semanas de lunes a domingo, con los huecos de fuera del mes")
    func month() throws {
        // Diciembre de 2026 empieza en martes y acaba en jueves.
        let calendar = [Session]().calendar(of: YearMonth(of: "2026-12-01"))
        #expect(calendar.weeks.count == 5)
        #expect(calendar.weeks.allSatisfy { $0.count == 7 })
        #expect(calendar.weeks[0][0] == nil)
        #expect(calendar.weeks[0][1]?.date == "2026-12-01")
        #expect(calendar.weeks[4][3]?.date == "2026-12-31")
        #expect(calendar.weeks[4][4] == nil)
        #expect(calendar.days.count == 31)
        #expect(calendar.days.allSatisfy { $0.routineID == nil })
    }

    @Test("un mes que empieza en domingo tiene seis semanas")
    func startsOnSunday() {
        let calendar = [Session]().calendar(of: YearMonth(of: "2026-11-01"))
        #expect(calendar.weeks.count == 6)
        #expect(calendar.weeks[0].prefix(6).allSatisfy { $0 == nil })
        #expect(calendar.weeks[0][6]?.date == "2026-11-01")
        #expect(calendar.weeks[5][0]?.date == "2026-11-30")
    }

    @Test("cada día con la rutina que se hizo, también si ya no existe; sin terminar, nada")
    func routines() {
        let history = [done("2026-12-02", .day2), done("2026-12-04", "VIEJA"), makeSession("2026-12-07"), done("2026-11-30")]
        let days = history.calendar(of: YearMonth(of: "2026-12-01")).days
        #expect(days.filter { $0.routineID != nil } == [
            CalendarDay(date: "2026-12-02", routineID: .day2), CalendarDay(date: "2026-12-04", routineID: "VIEJA"),
        ])
    }

    @Test("el año entero, también bisiesto", arguments: [(2026, 365), (2028, 366)])
    func year(year: Int, days: Int) {
        let calendar = [done("2026-07-01", .day3)].calendar(ofYear: year)
        #expect(calendar.days.count == days)
        #expect(calendar.weeks.count == 53)
        #expect(calendar.days.filter { $0.routineID == .day3 }.count == (year == 2026 ? 1 : 0))
    }

    // 2026 va de jueves a jueves: 53 semanas ISO. 2028 empieza en sábado. 2040 empieza en domingo y es
    // bisiesto: su último día cae en una semana 54.
    @Test("las semanas del año: el 1 de enero en la primera y el 31 de diciembre en la última")
    func yearEdges() {
        let long = [Session]().calendar(ofYear: 2026)
        #expect(long.weeks[0][3]?.date == "2026-01-01")
        #expect(long.weeks[52][3]?.date == "2026-12-31")
        let longest = [Session]().calendar(ofYear: 2040)
        #expect(longest.weeks.count == 54)
        #expect(longest.weeks[0][6]?.date == "2040-01-01")
        #expect(longest.weeks[53][0]?.date == "2040-12-31")
    }
}

@Suite("Los meses del calendario")
struct CalendarMonthsTests {
    private func month(_ date: LocalDate) -> YearMonth { YearMonth(of: date) }

    @Test("desde el del primer entreno terminado hasta el de hoy, aunque este aún no tenga ninguno")
    func range() {
        let history = [done("2026-11-02"), makeSession("2026-01-07"), done("2025-10-30")]
        #expect(history.calendarMonths(today: "2026-12-14") == month("2025-10-01")...month("2026-12-01"))
    }

    @Test("sin entrenos terminados, o con fecha de después de hoy, solo el de hoy")
    func onlyCurrent() {
        let current = month("2026-12-01")...month("2026-12-01")
        #expect([Session]().calendarMonths(today: "2026-12-14") == current)
        #expect([done("2027-02-01")].calendarMonths(today: "2026-12-14") == current)
    }
}
