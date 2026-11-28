#if canImport(HealthKit)
import Application
import Domain
import Foundation
import HealthKit

/// Lo que hay en Salud para el `salud.json` (#104, #114): las medidas del cuerpo, lo comido, la FC
/// en reposo y la VFC; los pasos y la energía activa de cada día; los tramos del sueño, y el sexo y
/// el nacimiento del perfil. La primera vez pide permiso para leerlo (la hoja sale solo si falta
/// alguno, con la app delante: tras añadir tipos, solo pregunta por los nuevos). Sin permiso, Salud
/// no da error en las medidas: no enseña nada.
public struct HealthKitSampleSource: HealthSampleSource {
    public init() {}

    public func read(trackingSince trackingStart: LocalDate) async throws(HealthReadError) -> HealthReading {
        guard HKHealthStore.isHealthDataAvailable() else { throw .unavailable }
        let store = HKHealthStore()
        let since = Self.startOfDay(trackingStart)
        do {
            try await store.requestAuthorization(toShare: [], read: Self.readTypes)
            var samples: [HealthSample] = []
            for quantity in HealthQuantity.allCases {
                let (type, unit, scale) = Self.type(of: quantity)
                let predicate = quantity.isTracking ? HKQuery.predicateForSamples(withStart: since, end: nil) : nil
                let found = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: type, predicate: predicate)],
                                                              sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
                samples += found.map { Self.sample($0, quantity: quantity, value: $0.quantity.doubleValue(for: unit) * scale) }
            }
            var dailyTotals: [HealthDailyTotal] = []
            for quantity in HealthDailyQuantity.allCases {
                dailyTotals += try await Self.dailyTotals(of: quantity, since: since, in: store)
            }
            return HealthReading(samples: samples, dailyTotals: dailyTotals, sleep: try await Self.sleep(since: since, in: store),
                                 profile: Self.profile(in: store))
        } catch {
            throw .failed
        }
    }

    private static var readTypes: Set<HKObjectType> {
        let quantities: [HKObjectType] = HealthQuantity.allCases.map { type(of: $0).type }
            + HealthDailyQuantity.allCases.map { type(of: $0).type }
        let others: [HKObjectType] = [HKCategoryType(.sleepAnalysis), HKCharacteristicType(.biologicalSex),
                                      HKCharacteristicType(.dateOfBirth)]
        return Set(quantities + others)
    }

    /// El tipo de Salud de cada medida, y cómo pasarlo a su unidad (`HealthQuantity`): el % de
    /// grasa, Salud lo da de 0 a 1.
    private static func type(of quantity: HealthQuantity) -> (type: HKQuantityType, unit: HKUnit, scale: Double) {
        switch quantity {
        case .bodyMass: (HKQuantityType(.bodyMass), .gramUnit(with: .kilo), 1)
        case .bodyFatPercentage: (HKQuantityType(.bodyFatPercentage), .percent(), 100)
        case .leanBodyMass: (HKQuantityType(.leanBodyMass), .gramUnit(with: .kilo), 1)
        case .waistCircumference: (HKQuantityType(.waistCircumference), .meterUnit(with: .centi), 1)
        case .height: (HKQuantityType(.height), .meterUnit(with: .centi), 1)
        case .dietaryEnergy: (HKQuantityType(.dietaryEnergyConsumed), .kilocalorie(), 1)
        case .protein: (HKQuantityType(.dietaryProtein), .gram(), 1)
        case .fat: (HKQuantityType(.dietaryFatTotal), .gram(), 1)
        case .carbohydrates: (HKQuantityType(.dietaryCarbohydrates), .gram(), 1)
        case .restingHeartRate: (HKQuantityType(.restingHeartRate), .count().unitDivided(by: .minute()), 1)
        case .heartRateVariability: (HKQuantityType(.heartRateVariabilitySDNN), .secondUnit(with: .milli), 1)
        }
    }

    private static func type(of quantity: HealthDailyQuantity) -> (type: HKQuantityType, unit: HKUnit) {
        switch quantity {
        case .steps: (HKQuantityType(.stepCount), .count())
        case .activeEnergy: (HKQuantityType(.activeEnergyBurned), .kilocalorie())
        }
    }

    /// El total de cada día local, el que enseña Salud: sin contar dos veces lo que miden a la vez
    /// el iPhone y el reloj, que sumar las medidas sí haría.
    private static func dailyTotals(of quantity: HealthDailyQuantity, since start: Date, in store: HKHealthStore) async throws
        -> [HealthDailyTotal] {
        let (type, unit) = type(of: quantity)
        let collection = try await HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: start, end: nil)),
            options: .cumulativeSum, anchorDate: start, intervalComponents: DateComponents(day: 1)
        ).result(for: store)
        return collection.statistics().compactMap { statistics in
            statistics.sumQuantity().map {
                HealthDailyTotal(date: localDate(statistics.startDate), quantity: quantity, value: $0.doubleValue(for: unit))
            }
        }
    }

    private static func sleep(since start: Date, in store: HKHealthStore) async throws -> [SleepInterval] {
        let found = try await HKSampleQueryDescriptor(
            predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: HKQuery.predicateForSamples(withStart: start, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        ).result(for: store)
        return found.compactMap { sample in
            guard let stage = HKCategoryValueSleepAnalysis(rawValue: sample.value).flatMap(stage) else { return nil }
            let timeZone = timeZone(of: sample)
            let source = sample.sourceRevision.source
            return SleepInterval(id: sample.uuid.uuidString, stage: stage, start: instant(sample.startDate, in: timeZone),
                                 end: instant(sample.endDate, in: timeZone),
                                 source: HealthSource(bundleID: source.bundleIdentifier, name: source.name))
        }
    }

    /// `nil` si es un valor que aún no conocemos.
    private static func stage(_ value: HKCategoryValueSleepAnalysis) -> SleepStage? {
        switch value {
        case .inBed: .inBed
        case .asleepUnspecified: .asleep
        case .asleepCore: .core
        case .asleepDeep: .deep
        case .asleepREM: .rem
        case .awake: .awake
        @unknown default: nil
        }
    }

    /// El sexo y el nacimiento. Sin permiso, Salud puede dar error o «sin poner»: en los dos casos,
    /// sin ese dato, y lo demás se sube igual.
    private static func profile(in store: HKHealthStore) -> HealthProfile {
        let sex: BiologicalSex? = switch (try? store.biologicalSex())?.biologicalSex {
        case .male?: .male
        case .female?: .female
        case .other?: .other
        default: nil
        }
        let birth = try? store.dateOfBirthComponents()
        let birthDate = birth.flatMap { components in
            components.year.flatMap { year in
                components.month.flatMap { month in components.day.flatMap { LocalDate(year: year, month: month, day: $0) } }
            }
        }
        return HealthProfile(sex: sex, birthDate: birthDate)
    }

    private static func sample(_ sample: HKQuantitySample, quantity: HealthQuantity, value: Double) -> HealthSample {
        let timeZone = timeZone(of: sample)
        let source = sample.sourceRevision.source
        return HealthSample(
            id: sample.uuid.uuidString,
            quantity: quantity,
            value: value,
            start: instant(sample.startDate, in: timeZone),
            end: instant(sample.endDate, in: timeZone),
            source: HealthSource(bundleID: source.bundleIdentifier, name: source.name),
            device: sample.device.map { HealthDevice(name: $0.name, manufacturer: $0.manufacturer, model: $0.model) }
        )
    }

    /// La zona horaria de la medida, si quien la escribió la dijo; si no, la del iPhone.
    private static func timeZone(of sample: HKSample) -> TimeZone {
        (sample.metadata?[HKMetadataKeyTimeZone] as? String).flatMap(TimeZone.init(identifier:)) ?? .current
    }

    private static func instant(_ date: Date, in timeZone: TimeZone) -> Instant {
        Instant(secondsSinceEpoch: Int(date.timeIntervalSince1970.rounded(.down)), utcOffsetSeconds: timeZone.secondsFromGMT(for: date))
    }

    /// Las 0:00 de ese día en la zona del iPhone (la de los días de las estadísticas).
    private static func startOfDay(_ day: LocalDate) -> Date {
        Calendar.current.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) ?? .distantPast
    }

    private static func localDate(_ date: Date) -> LocalDate {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return LocalDate(year: components.year ?? 1970, month: components.month ?? 1, day: components.day ?? 1)
            ?? LocalDate(daysSinceEpoch: 0)
    }
}
#endif
