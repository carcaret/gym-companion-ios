import Domain
import Foundation

/// Traducción entre `HealthRecord` y el `salud.json` (#104, #114): JSON con dos espacios, claves en
/// español y siempre en el mismo orden, para que lo mismo dé siempre los mismos bytes y los commits
/// solo muestren lo que cambia. Sin fecha de generación: la dice el commit, y si no, el fichero
/// cambiaría cada vez.
///
/// Un momento se escribe con su diferencia con UTC (`2026-11-01T09:27:38+01:00`); una medida de día
/// entero, solo con la fecha. En las medidas sueltas (pesajes, cintura, estatura, FC en reposo) van
/// en claves distintas (`en` o `fecha`); en las básculas, en la misma (la primera y la última medida
/// pueden ser de las dos clases).
///
/// Lo que añadió #114 (perfil, estatura, actividad, sueño, FC en reposo y VFC) es optativo al leer:
/// un fichero de antes, sin esas claves, es de la misma versión (añadir claves no rompe a quien lo lee).
public enum HealthRecordFormat {
    public static let version = 1

    public static func json(from record: HealthRecord) -> Data {
        Data(value(from: record).stringified().utf8)
    }

    /// `nil` si no es un `salud.json` de esta versión.
    public static func record(from json: Data) -> HealthRecord? {
        guard let root = JSONValue(parsing: json), root["version"] == .number(Double(version)),
              let scales = items(root["basculas"], scale), let weighings = items(root["pesajes"], weighing),
              let waist = items(root["cintura"], waistMeasurement), let nutrition = items(root["nutricion"], dailyNutrition),
              let profile = root["perfil"] == nil ? HealthProfile() : healthProfile(root["perfil"]!),
              let height = items(root["estatura"] ?? .array([]), heightMeasurement),
              let activity = items(root["actividad"] ?? .array([]), dailyActivity),
              let sleep = items(root["sueno"] ?? .array([]), sleepNight),
              let restingHeartRate = items(root["fcReposo"] ?? .array([]), restingHeartRateMeasurement),
              let heartRateVariability = items(root["vfc"] ?? .array([]), dailyHeartRateVariability)
        else { return nil }
        return HealthRecord(profile: profile, scales: scales, weighings: weighings, waist: waist, height: height, nutrition: nutrition,
                            activity: activity, sleep: sleep, restingHeartRate: restingHeartRate,
                            heartRateVariability: heartRateVariability)
    }

    // MARK: - Escribir

    private static func value(from record: HealthRecord) -> JSONValue {
        .object([
            ("version", .number(Double(version))),
            ("perfil", value(record.profile)),
            ("basculas", .array(record.scales.map(value))),
            ("pesajes", .array(record.weighings.map(value))),
            ("cintura", .array(record.waist.map(value))),
            ("estatura", .array(record.height.map(value))),
            ("nutricion", .array(record.nutrition.map(value))),
            ("actividad", .array(record.activity.map(value))),
            ("sueno", .array(record.sleep.map(value))),
            ("fcReposo", .array(record.restingHeartRate.map(value))),
            ("vfc", .array(record.heartRateVariability.map(value))),
        ])
    }

    private static func value(_ profile: HealthProfile) -> JSONValue {
        .object(optional([("sexo", profile.sex.map { .string(text($0)) }), ("nacimiento", profile.birthDate.map { .string($0.iso) })]))
    }

    /// Lo que dice Salud, en español.
    private static func text(_ sex: BiologicalSex) -> String {
        switch sex {
        case .male: "hombre"
        case .female: "mujer"
        case .other: "otro"
        }
    }

    private static func value(_ scale: Scale) -> JSONValue {
        var members: [(key: String, value: JSONValue)] = [
            ("id", .string(scale.id)), ("nombre", .string(scale.source.name)), ("origen", .string(scale.source.bundleID)),
        ]
        if let device = scale.device {
            members.append(("aparato", .object(optional([("nombre", device.name.map(JSONValue.string)),
                                                         ("fabricante", device.manufacturer.map(JSONValue.string)),
                                                         ("modelo", device.model.map(JSONValue.string))]))))
        }
        members += [("primeraMedida", .string(text(scale.firstMeasurement))), ("ultimaMedida", .string(text(scale.lastMeasurement)))]
        return .object(members)
    }

    private static func value(_ weighing: Weighing) -> JSONValue {
        .object([("id", .string(weighing.id)), time(weighing.time), ("bascula", .string(weighing.scaleID))]
            + optional([("pesoKg", weighing.weightKg.map(JSONValue.number)), ("grasaPct", weighing.bodyFatPercent.map(JSONValue.number)),
                        ("magraKg", weighing.leanMassKg.map(JSONValue.number))]))
    }

    private static func value(_ waist: WaistMeasurement) -> JSONValue {
        .object([("id", .string(waist.id)), time(waist.time), ("cm", .number(waist.centimeters))])
    }

    private static func value(_ height: HeightMeasurement) -> JSONValue {
        .object([("id", .string(height.id)), time(height.time), ("cm", .number(height.centimeters))])
    }

    private static func value(_ activity: DailyActivity) -> JSONValue {
        .object([("fecha", .string(activity.date.iso))]
            + optional([("pasos", wholeNumber(activity.steps)), ("kcalActivas", activity.activeKilocalories.map(JSONValue.number))]))
    }

    private static func value(_ night: SleepNight) -> JSONValue {
        .object([("fecha", .string(night.date.iso)), ("origen", .string(night.source)), ("desde", .string(text(.instant(night.start)))),
                 ("hasta", .string(text(.instant(night.end)))), ("dormidoMin", .number(Double(night.asleepMinutes)))]
            + optional([("profundoMin", wholeNumber(night.deepMinutes)), ("remMin", wholeNumber(night.remMinutes)),
                        ("ligeroMin", wholeNumber(night.coreMinutes)), ("despiertoMin", wholeNumber(night.awakeMinutes))]))
    }

    private static func wholeNumber(_ value: Int?) -> JSONValue? {
        value.map { .number(Double($0)) }
    }

    private static func value(_ heartRate: RestingHeartRate) -> JSONValue {
        .object([("id", .string(heartRate.id)), time(heartRate.time), ("lpm", .number(heartRate.beatsPerMinute))])
    }

    private static func value(_ variability: DailyHeartRateVariability) -> JSONValue {
        .object([("fecha", .string(variability.date.iso)), ("ms", .number(variability.milliseconds)),
                 ("n", .number(Double(variability.count)))])
    }

    private static func value(_ nutrition: DailyNutrition) -> JSONValue {
        .object([("fecha", .string(nutrition.date.iso)), ("origen", .string(nutrition.source))]
            + optional([("kcal", nutrition.kilocalories.map(JSONValue.number)), ("proteinaG", nutrition.proteinGrams.map(JSONValue.number)),
                        ("grasaG", nutrition.fatGrams.map(JSONValue.number)),
                        ("carbohidratosG", nutrition.carbohydrateGrams.map(JSONValue.number))]))
    }

    /// Lo que no hay no se escribe.
    private static func optional(_ members: [(String, JSONValue?)]) -> [(key: String, value: JSONValue)] {
        members.compactMap { key, value in value.map { (key, $0) } }
    }

    private static func time(_ time: MeasurementTime) -> (key: String, value: JSONValue) {
        switch time {
        case .instant: ("en", .string(text(time)))
        case .day: ("fecha", .string(text(time)))
        }
    }

    /// `2026-11-01T09:27:38+01:00` o `2025-07-04`.
    static func text(_ time: MeasurementTime) -> String {
        switch time {
        case .day(let day): return day.iso
        case .instant(let instant):
            let (hour, minute, second) = instant.localTime
            let offset = abs(instant.utcOffsetSeconds)
            let sign = instant.utcOffsetSeconds < 0 ? "-" : "+"
            return "\(instant.localDate.iso)T\(two(hour)):\(two(minute)):\(two(second))\(sign)\(two(offset / 3600)):\(two(offset % 3600 / 60))"
        }
    }

    private static func two(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    // MARK: - Leer

    /// Cada elemento de una lista; `nil` si no es una lista o algún elemento no vale.
    private static func items<Item>(_ value: JSONValue?, _ item: (JSONValue) -> Item?) -> [Item]? {
        guard case .array(let values)? = value else { return nil }
        let items = values.map(item)
        return items.contains { $0 == nil } ? nil : items.compactMap { $0 }
    }

    private static func string(_ value: JSONValue?) -> String? {
        guard case .string(let text)? = value else { return nil }
        return text
    }

    /// Ausente es `nil`; presente y sin ser un número, inválido.
    private static func number(_ value: JSONValue?) -> Double?? {
        switch value {
        case nil: .some(nil)
        case .number(let number)?: .some(number)
        default: nil
        }
    }

    /// Ausente es `nil`; presente y sin ser un número entero, inválido.
    private static func integer(_ value: JSONValue?) -> Int?? {
        switch number(value) {
        case .some(nil): .some(nil)
        case .some(let number?): Int(exactly: number).map { .some($0) }
        case nil: nil
        }
    }

    private static func healthProfile(_ value: JSONValue) -> HealthProfile? {
        guard case .object = value else { return nil }
        let sex: BiologicalSex?
        switch value["sexo"] {
        case nil: sex = nil
        case .string(let text)?:
            guard let known = BiologicalSex.allCases.first(where: { self.text($0) == text }) else { return nil }
            sex = known
        default: return nil
        }
        let birthDate: LocalDate?
        switch value["nacimiento"] {
        case nil: birthDate = nil
        case .string(let text)?:
            guard let date = LocalDate(iso: text) else { return nil }
            birthDate = date
        default: return nil
        }
        return HealthProfile(sex: sex, birthDate: birthDate)
    }

    private static func scale(_ value: JSONValue) -> Scale? {
        guard let id = string(value["id"]), let name = string(value["nombre"]), let bundleID = string(value["origen"]),
              let first = string(value["primeraMedida"]).flatMap(time), let last = string(value["ultimaMedida"]).flatMap(time)
        else { return nil }
        let device = value["aparato"].map {
            HealthDevice(name: string($0["nombre"]), manufacturer: string($0["fabricante"]), model: string($0["modelo"]))
        }
        return Scale(id: id, source: HealthSource(bundleID: bundleID, name: name), device: device, firstMeasurement: first,
                     lastMeasurement: last)
    }

    private static func weighing(_ value: JSONValue) -> Weighing? {
        guard let id = string(value["id"]), let time = measurementTime(value), let scaleID = string(value["bascula"]),
              let weight = number(value["pesoKg"]), let fat = number(value["grasaPct"]), let lean = number(value["magraKg"])
        else { return nil }
        return Weighing(id: id, time: time, scaleID: scaleID, weightKg: weight, bodyFatPercent: fat, leanMassKg: lean)
    }

    private static func waistMeasurement(_ value: JSONValue) -> WaistMeasurement? {
        guard let id = string(value["id"]), let time = measurementTime(value), let centimeters = number(value["cm"]) ?? nil
        else { return nil }
        return WaistMeasurement(id: id, time: time, centimeters: centimeters)
    }

    private static func heightMeasurement(_ value: JSONValue) -> HeightMeasurement? {
        guard let id = string(value["id"]), let time = measurementTime(value), let centimeters = number(value["cm"]) ?? nil
        else { return nil }
        return HeightMeasurement(id: id, time: time, centimeters: centimeters)
    }

    private static func dailyActivity(_ value: JSONValue) -> DailyActivity? {
        guard let date = string(value["fecha"]).flatMap(LocalDate.init(iso:)), let steps = integer(value["pasos"]),
              let kilocalories = number(value["kcalActivas"])
        else { return nil }
        return DailyActivity(date: date, steps: steps, activeKilocalories: kilocalories)
    }

    private static func sleepNight(_ value: JSONValue) -> SleepNight? {
        guard let date = string(value["fecha"]).flatMap(LocalDate.init(iso:)), let source = string(value["origen"]),
              case .instant(let start)? = string(value["desde"]).flatMap(time),
              case .instant(let end)? = string(value["hasta"]).flatMap(time),
              let asleep = integer(value["dormidoMin"]) ?? nil, let deep = integer(value["profundoMin"]), let rem = integer(value["remMin"]),
              let core = integer(value["ligeroMin"]), let awake = integer(value["despiertoMin"])
        else { return nil }
        return SleepNight(date: date, source: source, start: start, end: end, asleepMinutes: asleep, deepMinutes: deep, remMinutes: rem,
                          coreMinutes: core, awakeMinutes: awake)
    }

    private static func restingHeartRateMeasurement(_ value: JSONValue) -> RestingHeartRate? {
        guard let id = string(value["id"]), let time = measurementTime(value), let beats = number(value["lpm"]) ?? nil
        else { return nil }
        return RestingHeartRate(id: id, time: time, beatsPerMinute: beats)
    }

    private static func dailyHeartRateVariability(_ value: JSONValue) -> DailyHeartRateVariability? {
        guard let date = string(value["fecha"]).flatMap(LocalDate.init(iso:)), let milliseconds = number(value["ms"]) ?? nil,
              let count = integer(value["n"]) ?? nil
        else { return nil }
        return DailyHeartRateVariability(date: date, milliseconds: milliseconds, count: count)
    }

    private static func dailyNutrition(_ value: JSONValue) -> DailyNutrition? {
        guard let date = string(value["fecha"]).flatMap(LocalDate.init(iso:)), let source = string(value["origen"]),
              let kilocalories = number(value["kcal"]), let protein = number(value["proteinaG"]), let fat = number(value["grasaG"]),
              let carbohydrates = number(value["carbohidratosG"])
        else { return nil }
        return DailyNutrition(date: date, source: source, kilocalories: kilocalories, proteinGrams: protein, fatGrams: fat,
                              carbohydrateGrams: carbohydrates)
    }

    /// `en` (un momento) o `fecha` (un día entero).
    private static func measurementTime(_ value: JSONValue) -> MeasurementTime? {
        if let text = string(value["en"]) {
            guard case .instant(let instant)? = time(text) else { return nil }
            return .instant(instant)
        }
        return string(value["fecha"]).flatMap(LocalDate.init(iso:)).map(MeasurementTime.day)
    }

    /// Lee lo que escribe `text`.
    static func time(_ text: String) -> MeasurementTime? {
        if let day = LocalDate(iso: text) { return .day(day) }
        // 2026-11-01T09:27:38+01:00
        let characters = Array(text)
        guard characters.count == 25, characters[10] == "T", characters[13] == ":", characters[16] == ":", characters[22] == ":",
              let day = LocalDate(iso: String(characters[0..<10])), "+-".contains(characters[19]),
              let hour = Int(String(characters[11..<13])), let minute = Int(String(characters[14..<16])),
              let second = Int(String(characters[17..<19])), let offsetHours = Int(String(characters[20..<22])),
              let offsetMinutes = Int(String(characters[23..<25]))
        else { return nil }
        let offset = (characters[19] == "-" ? -1 : 1) * (offsetHours * 3600 + offsetMinutes * 60)
        return Instant(day, hour: hour, minute: minute, second: second, utcOffsetSeconds: offset).map(MeasurementTime.instant)
    }
}
