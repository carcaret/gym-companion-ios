import Domain
import Testing

// El sueño en el `salud.json` (#114): una noche por día, la del despertar, con la app que más detalle da.

private let watch = HealthSource(bundleID: "com.apple.health.reloj", name: "Apple Watch")
private let manual = HealthSource(bundleID: "com.apple.Health", name: "Salud")
private let iPhone = HealthSource(bundleID: "com.apple.health.iphone", name: "iPhone")

private func at(_ day: String, _ hour: Int, _ minute: Int, offset: Int = 3600) -> Instant {
    Instant(LocalDate(day), hour: hour, minute: minute, utcOffsetSeconds: offset)!
}

private func interval(_ id: String, _ stage: SleepStage, _ start: Instant, _ end: Instant, _ source: HealthSource = watch) -> SleepInterval {
    SleepInterval(id: id, stage: stage, start: start, end: end, source: source)
}

private func nights(_ intervals: [SleepInterval]) -> [SleepNight] {
    HealthRecord(reading: HealthReading(sleep: intervals)).sleep
}

/// Una noche del reloj del 1 al 2 de noviembre, de 23:30 a 7:10, con sus fases.
private let watchNight = [
    interval("w1", .core, at("2026-11-01", 23, 30), at("2026-11-02", 0, 30)),
    interval("w2", .deep, at("2026-11-02", 0, 30), at("2026-11-02", 1, 28)),
    interval("w3", .awake, at("2026-11-02", 1, 28), at("2026-11-02", 1, 40)),
    interval("w4", .rem, at("2026-11-02", 1, 40), at("2026-11-02", 3, 15)),
    interval("w5", .core, at("2026-11-02", 3, 15), at("2026-11-02", 7, 0)),
    interval("w6", .awake, at("2026-11-02", 7, 0), at("2026-11-02", 7, 10)),
]

@Suite("SleepNight: el resumen de cada noche")
struct SleepNightTests {
    @Test("una noche del reloj: del primer al último tramo, cada fase sumada y el día en que te despiertas")
    func watchNightSummary() {
        #expect(nights(watchNight) == [SleepNight(
            date: "2026-11-02", source: "Apple Watch", start: at("2026-11-01", 23, 30), end: at("2026-11-02", 7, 10),
            asleepMinutes: 438, deepMinutes: 58, remMinutes: 95, coreMinutes: 285, awakeMinutes: 22
        )])
    }

    @Test("lo apuntado a mano solo dice «dormido»: las fases que no vienen no se escriben")
    func onlyAsleep() {
        let night = nights([interval("m", .asleep, at("2026-11-01", 23, 0), at("2026-11-02", 7, 0), manual)])
        #expect(night == [SleepNight(date: "2026-11-02", source: "Salud", start: at("2026-11-01", 23, 0), end: at("2026-11-02", 7, 0),
                                     asleepMinutes: 480)])
    }

    @Test("«en la cama» no cuenta: no dice si dormías")
    func inBedIgnored() {
        #expect(nights([interval("c", .inBed, at("2026-11-01", 22, 0), at("2026-11-02", 8, 0), iPhone)]).isEmpty)
        #expect(nights(watchNight + [interval("c", .inBed, at("2026-11-01", 22, 0), at("2026-11-02", 8, 0), watch)]).first?.start
            == at("2026-11-01", 23, 30))
    }

    @Test("con dos apps la misma noche manda la de más fases (el reloj), aunque la otra diga más tiempo")
    func moreDetailWins() {
        let manualNight = interval("m", .asleep, at("2026-11-01", 22, 0), at("2026-11-02", 8, 0), manual)
        #expect(nights([manualNight] + watchNight).map(\.source) == ["Apple Watch"])
        #expect(nights(watchNight + [manualNight]).map(\.source) == ["Apple Watch"], "El orden de los tramos no importa")
    }

    @Test("a igualdad de fases, la de más tiempo dormido")
    func longerWins() {
        let night = nights([
            interval("a", .asleep, at("2026-11-01", 23, 0), at("2026-11-02", 6, 0), manual),
            interval("b", .asleep, at("2026-11-01", 23, 0), at("2026-11-02", 7, 0), iPhone),
        ])
        #expect(night.map(\.source) == ["iPhone"])
    }

    @Test("despertarse un rato es la misma noche; una siesta, con más de 3 horas de hueco, otra, y manda la más larga")
    func gapsAndNaps() {
        let night = nights([
            interval("1", .asleep, at("2026-11-01", 23, 0), at("2026-11-02", 2, 0)),
            interval("2", .asleep, at("2026-11-02", 5, 0), at("2026-11-02", 8, 0)),
            interval("siesta", .asleep, at("2026-11-02", 15, 0), at("2026-11-02", 15, 30)),
        ])
        #expect(night.count == 1)
        #expect(night.first?.start == at("2026-11-01", 23, 0))
        #expect(night.first?.end == at("2026-11-02", 8, 0))
        #expect(night.first?.asleepMinutes == 360)
        #expect(SleepNight.maximumGapSeconds == 3 * 3600)
    }

    @Test("solo despierto no es una noche")
    func onlyAwake() {
        #expect(nights([interval("d", .awake, at("2026-11-02", 3, 0), at("2026-11-02", 3, 20))]).isEmpty)
    }

    @Test("una noche por día, por orden, con el día de la hora local en que te despiertas")
    func severalNights() {
        let second = [interval("x", .asleep, at("2026-11-02", 23, 0), at("2026-11-03", 6, 30))]
        #expect(nights(second + watchNight).map(\.date) == ["2026-11-02", "2026-11-03"])
        // Despertarse a las 0:30 en España es aún el día anterior en UTC.
        let late = nights([interval("t", .asleep, at("2026-11-04", 20, 0), at("2026-11-05", 0, 30))])
        #expect(late.map(\.date) == ["2026-11-05"])
    }
}
