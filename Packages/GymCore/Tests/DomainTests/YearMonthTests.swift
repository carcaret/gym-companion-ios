import Domain
import Testing

@Suite("Mes del calendario")
struct YearMonthTests {
    @Test("el mes de una fecha, con su primer y su último día")
    func bounds() {
        let month = YearMonth(of: "2026-12-14")
        #expect(month == YearMonth(year: 2026, month: 12))
        #expect(month.firstDay == "2026-12-01")
        #expect(month.lastDay == "2026-12-31")
        #expect(month.dayCount == 31)
    }

    @Test("un mes que no existe es nil")
    func invalid() {
        #expect(YearMonth(year: 2026, month: 0) == nil)
        #expect(YearMonth(year: 2026, month: 13) == nil)
    }

    @Test("febrero, normal y bisiesto")
    func february() {
        #expect(YearMonth(of: "2027-02-10").dayCount == 28)
        #expect(YearMonth(of: "2028-02-10").lastDay == "2028-02-29")
    }

    @Test("sumar y restar meses cambia de año")
    func adding() {
        #expect(YearMonth(of: "2026-12-14").adding(months: 1) == YearMonth(of: "2027-01-01"))
        #expect(YearMonth(of: "2027-01-31").adding(months: -1) == YearMonth(of: "2026-12-01"))
        #expect(YearMonth(of: "2026-03-31").adding(months: -25) == YearMonth(of: "2024-02-01"))
    }

    @Test("el orden y las fechas que contiene")
    func order() {
        let december = YearMonth(of: "2026-12-14")
        #expect(december < YearMonth(of: "2027-01-01"))
        #expect(YearMonth(of: "2026-11-30") < december)
        #expect(december.contains("2026-12-31"))
        #expect(!december.contains("2025-12-31"))
    }
}
