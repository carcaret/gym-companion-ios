import Domain

/// Medidas de ejemplo de Salud, para los tests.
public enum HealthFixtures {
    public static let spain = 3600
    public static let fitdays = HealthSource(bundleID: "com.fitdays.fitdays", name: "Fitdays")
    public static let macroFactor = HealthSource(bundleID: "com.sbs.diet", name: "MacroFactor")
    public static let scaleDevice = HealthDevice(name: "Báscula", manufacturer: "Healthkeep", model: "FG2016LB")

    public static func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0,
                          offset: Int = spain) -> Instant {
        Instant(LocalDate(year: year, month: month, day: day)!, hour: hour, minute: minute, second: second, utcOffsetSeconds: offset)!
    }

    /// Lo que escribe la báscula en un pesaje (peso, % de grasa y masa sin grasa a la vez).
    public static func weighing(_ id: String, at time: Instant, weight: Double, fat: Double, lean: Double,
                                device: HealthDevice? = nil) -> [HealthSample] {
        [
            HealthSample(id: id, quantity: .bodyMass, value: weight, start: time, source: fitdays, device: device),
            HealthSample(id: "\(id)-grasa", quantity: .bodyFatPercentage, value: fat, start: time, source: fitdays, device: device),
            HealthSample(id: "\(id)-magra", quantity: .leanBodyMass, value: lean, start: time, source: fitdays, device: device),
        ]
    }

    public static let samples: [HealthSample] = weighing("p1", at: at(2026, 10, 31, 8, 2, 11), weight: 73.1, fat: 19.7, lean: 58.7)
        + weighing("p2", at: at(2026, 11, 1, 9, 27, 38), weight: 73.3, fat: 19.8, lean: 58.79, device: scaleDevice)
        + [
            HealthSample(id: "mf", quantity: .bodyMass, value: 72.8, start: at(2025, 7, 4, 0, 0), end: at(2025, 7, 4, 23, 59, 59),
                         source: macroFactor),
            HealthSample(id: "c1", quantity: .waistCircumference, value: 82.5, start: at(2026, 10, 20, 8, 15, offset: 7200),
                         source: HealthSource(bundleID: "com.apple.Health", name: "Salud")),
            HealthSample(id: "k1", quantity: .dietaryEnergy, value: 2531, start: at(2026, 10, 31, 9, 0), source: macroFactor),
            HealthSample(id: "q1", quantity: .protein, value: 160.5, start: at(2026, 10, 31, 9, 0), source: macroFactor),
            HealthSample(id: "k2", quantity: .dietaryEnergy, value: 1200, start: at(2026, 11, 1, 10, 0), source: macroFactor),
        ]

    public static let watch = HealthSource(bundleID: "com.apple.health.81C2E7A0", name: "Apple Watch")

    /// Las medidas, y de todo lo demás un poco: estatura, FC en reposo y VFC (una de antes de
    /// `HealthRecord.trackingStart`, que no se guarda), actividad, una noche del reloj y otra
    /// apuntada a mano, y el perfil.
    public static let reading = HealthReading(
        samples: samples + [
            HealthSample(id: "e1", quantity: .height, value: 178, start: at(2019, 5, 1, 10, 0),
                         source: HealthSource(bundleID: "com.apple.Health", name: "Salud")),
            HealthSample(id: "r1", quantity: .restingHeartRate, value: 52, start: at(2026, 11, 1, 7, 12), source: watch),
            HealthSample(id: "v1", quantity: .heartRateVariability, value: 45.2, start: at(2026, 11, 1, 3, 10), source: watch),
            HealthSample(id: "v2", quantity: .heartRateVariability, value: 51.4, start: at(2026, 11, 1, 14, 0), source: watch),
            HealthSample(id: "v0", quantity: .heartRateVariability, value: 60, start: at(2025, 3, 1, 14, 0), source: watch),
        ],
        dailyTotals: [
            HealthDailyTotal(date: LocalDate(year: 2026, month: 10, day: 31)!, quantity: .steps, value: 8423),
            HealthDailyTotal(date: LocalDate(year: 2026, month: 10, day: 31)!, quantity: .activeEnergy, value: 512.3),
            HealthDailyTotal(date: LocalDate(year: 2026, month: 11, day: 1)!, quantity: .steps, value: 3150),
        ],
        sleep: [
            SleepInterval(id: "s1", stage: .core, start: at(2026, 10, 31, 23, 40), end: at(2026, 11, 1, 1, 0), source: watch),
            SleepInterval(id: "s2", stage: .deep, start: at(2026, 11, 1, 1, 0), end: at(2026, 11, 1, 2, 0), source: watch),
            SleepInterval(id: "s3", stage: .rem, start: at(2026, 11, 1, 2, 0), end: at(2026, 11, 1, 3, 30), source: watch),
            SleepInterval(id: "s4", stage: .awake, start: at(2026, 11, 1, 3, 30), end: at(2026, 11, 1, 3, 45), source: watch),
            SleepInterval(id: "s5", stage: .core, start: at(2026, 11, 1, 3, 45), end: at(2026, 11, 1, 7, 5), source: watch),
            SleepInterval(id: "m1", stage: .asleep, start: at(2026, 11, 1, 23, 0), end: at(2026, 11, 2, 7, 0),
                          source: HealthSource(bundleID: "com.apple.Health", name: "Salud")),
        ],
        profile: HealthProfile(sex: .male, birthDate: LocalDate(year: 1985, month: 3, day: 14)!)
    )

    public static let record = HealthRecord(reading: reading)
}
