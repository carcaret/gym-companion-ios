extension HealthRecord {
    /// Lo que se guarda de lo leído de Salud:
    ///
    /// - Pesajes: lo que una misma app (y aparato) escribió en el mismo momento es un pesaje; si
    ///   repite una medida en ese momento, son dos pesajes. Cada app (y aparato) es una báscula.
    /// - Cintura, estatura y FC en reposo: cada medida.
    /// - Nutrición: la suma de cada día (local) y app.
    /// - Actividad: los totales de cada día que da Salud, ya sin lo repetido entre el iPhone y el reloj.
    /// - VFC: la media de cada día (local).
    /// - Sueño: una noche por día (`SleepNight.nights`).
    /// - Actividad, sueño, FC en reposo y VFC, solo desde `trackingStart`.
    /// - Valores redondeados a lo que mide cada cosa (kg y % con 2 decimales; cm, g y ms con 1; kcal,
    ///   pasos y latidos enteros), para que el fichero no cambie por ruido de los decimales.
    /// - Todo en orden (fecha y luego id), para que lo mismo dé siempre el mismo fichero.
    public init(reading: HealthReading) {
        let samples = reading.samples
            .filter { !$0.quantity.isTracking || $0.start.localDate >= Self.trackingStart }
            .sorted { ($0.time, $0.id) < ($1.time, $1.id) }
        let weighingSamples = samples.filter(\.quantity.isWeighing)
        self.init(
            profile: reading.profile,
            scales: Self.scales(from: weighingSamples),
            weighings: Self.weighings(from: weighingSamples),
            waist: samples.filter { $0.quantity == .waistCircumference }.map {
                WaistMeasurement(id: $0.id, time: $0.time, centimeters: Self.rounded($0.value, decimals: 1))
            },
            height: samples.filter { $0.quantity == .height }.map {
                HeightMeasurement(id: $0.id, time: $0.time, centimeters: Self.rounded($0.value, decimals: 1))
            },
            nutrition: Self.nutrition(from: samples.filter(\.quantity.isNutrition)),
            activity: Self.activity(from: reading.dailyTotals.filter { $0.date >= Self.trackingStart }),
            sleep: SleepNight.nights(from: reading.sleep).filter { $0.date >= Self.trackingStart },
            restingHeartRate: samples.filter { $0.quantity == .restingHeartRate }.map {
                RestingHeartRate(id: $0.id, time: $0.time, beatsPerMinute: Self.rounded($0.value, decimals: 0))
            },
            heartRateVariability: Self.heartRateVariability(from: samples.filter { $0.quantity == .heartRateVariability })
        )
    }

    /// Solo medidas sueltas, sin totales, sueño ni perfil.
    public init(samples: [HealthSample]) {
        self.init(reading: HealthReading(samples: samples))
    }

    private static func scales(from samples: [HealthSample]) -> [Scale] {
        var scales: [Scale.ID: Scale] = [:]
        for sample in samples {
            let id = Scale.id(source: sample.source, device: sample.device)
            if var scale = scales[id] {
                scale.firstMeasurement = min(scale.firstMeasurement, sample.time)
                scale.lastMeasurement = max(scale.lastMeasurement, sample.time)
                scales[id] = scale
            } else {
                scales[id] = Scale(id: id, source: sample.source, device: sample.device, firstMeasurement: sample.time,
                                   lastMeasurement: sample.time)
            }
        }
        return scales.values.sorted { ($0.firstMeasurement, $0.id) < ($1.firstMeasurement, $1.id) }
    }

    private static func weighings(from samples: [HealthSample]) -> [Weighing] {
        struct Key: Hashable {
            var scaleID: Scale.ID
            var start: Instant
            var end: Instant
        }
        var order: [Key] = []
        var groups: [Key: [HealthSample]] = [:]
        for sample in samples {
            let key = Key(scaleID: Scale.id(source: sample.source, device: sample.device), start: sample.start, end: sample.end)
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(sample)
        }
        return order.flatMap { key in weighings(in: groups[key]!, scaleID: key.scaleID) }
    }

    /// Las medidas de un mismo momento: cada una va al primer pesaje que aún no la tiene.
    private static func weighings(in group: [HealthSample], scaleID: Scale.ID) -> [Weighing] {
        var weighings: [Weighing] = []
        for sample in group {
            let index: Int
            if let free = weighings.firstIndex(where: { !$0.has(sample.quantity) }) {
                index = free
            } else {
                weighings.append(Weighing(id: sample.id, time: sample.time, scaleID: scaleID))
                index = weighings.endIndex - 1
            }
            weighings[index].set(sample.quantity, rounded(sample.value, decimals: 2))
            // El pesaje se llama como su peso.
            if sample.quantity == .bodyMass { weighings[index].id = sample.id }
        }
        return weighings
    }

    private static func nutrition(from samples: [HealthSample]) -> [DailyNutrition] {
        struct Key: Hashable, Comparable {
            var date: LocalDate
            var source: String

            static func < (lhs: Key, rhs: Key) -> Bool { (lhs.date, lhs.source) < (rhs.date, rhs.source) }
        }
        var totals: [Key: [HealthQuantity: Double]] = [:]
        for sample in samples {
            totals[Key(date: sample.start.localDate, source: sample.source.name), default: [:]][sample.quantity, default: 0] += sample.value
        }
        return totals.keys.sorted().map { key in
            let total = totals[key]!
            return DailyNutrition(
                date: key.date, source: key.source,
                kilocalories: total[.dietaryEnergy].map { rounded($0, decimals: 0) },
                proteinGrams: total[.protein].map { rounded($0, decimals: 1) },
                fatGrams: total[.fat].map { rounded($0, decimals: 1) },
                carbohydrateGrams: total[.carbohydrates].map { rounded($0, decimals: 1) }
            )
        }
    }

    private static func activity(from totals: [HealthDailyTotal]) -> [DailyActivity] {
        var days: [LocalDate: DailyActivity] = [:]
        for total in totals {
            var day = days[total.date] ?? DailyActivity(date: total.date)
            switch total.quantity {
            case .steps: day.steps = (day.steps ?? 0) + Int(rounded(total.value, decimals: 0))
            case .activeEnergy: day.activeKilocalories = rounded((day.activeKilocalories ?? 0) + total.value, decimals: 0)
            }
            days[total.date] = day
        }
        return days.keys.sorted().map { days[$0]! }
    }

    private static func heartRateVariability(from samples: [HealthSample]) -> [DailyHeartRateVariability] {
        let days = Dictionary(grouping: samples) { $0.start.localDate }
        return days.keys.sorted().map { day in
            let values = days[day]!.map(\.value)
            return DailyHeartRateVariability(date: day, milliseconds: rounded(values.reduce(0, +) / Double(values.count), decimals: 1),
                                             count: values.count)
        }
    }

    static func rounded(_ value: Double, decimals: Int) -> Double {
        let scale = [1.0, 10, 100][decimals]
        return (value * scale).rounded() / scale
    }
}

private extension Weighing {
    func has(_ quantity: HealthQuantity) -> Bool {
        switch quantity {
        case .bodyMass: weightKg != nil
        case .bodyFatPercentage: bodyFatPercent != nil
        case .leanBodyMass: leanMassKg != nil
        default: false
        }
    }

    mutating func set(_ quantity: HealthQuantity, _ value: Double) {
        switch quantity {
        case .bodyMass: weightKg = value
        case .bodyFatPercentage: bodyFatPercent = value
        case .leanBodyMass: leanMassKg = value
        default: break
        }
    }
}
