import Adapters
import Domain
import Foundation
import GymCoreTesting
import Testing

private func day(_ iso: String) -> LocalDate { LocalDate(iso: iso)! }

@Suite("El salud.json")
struct HealthRecordFormatTests {
    private func text(_ record: HealthRecord) -> String {
        String(decoding: HealthRecordFormat.json(from: record), as: UTF8.self)
    }

    @Test("se escribe con dos espacios, las claves en español y en su orden, y sin lo que no hay")
    func writes() {
        let time = HealthFixtures.at(2026, 11, 1, 9, 27, 38)
        let record = HealthRecord(samples: HealthFixtures.weighing("p", at: time, weight: 73.3, fat: 19.8, lean: 58.79,
                                                                   device: HealthDevice(manufacturer: "Healthkeep", model: "FG2016LB"))
            + [HealthSample(id: "mf", quantity: .bodyMass, value: 72.8, start: HealthFixtures.at(2025, 7, 4, 0, 0),
                            end: HealthFixtures.at(2025, 7, 4, 23, 59, 59), source: HealthFixtures.macroFactor),
               HealthSample(id: "c", quantity: .waistCircumference, value: 82.5, start: time, source: HealthFixtures.fitdays),
               HealthSample(id: "k", quantity: .dietaryEnergy, value: 2531, start: time, source: HealthFixtures.macroFactor)])
        #expect(text(record) == """
        {
          "version": 1,
          "perfil": {},
          "basculas": [
            {
              "id": "com.sbs.diet",
              "nombre": "MacroFactor",
              "origen": "com.sbs.diet",
              "primeraMedida": "2025-07-04",
              "ultimaMedida": "2025-07-04"
            },
            {
              "id": "com.fitdays.fitdays#FG2016LB",
              "nombre": "Fitdays",
              "origen": "com.fitdays.fitdays",
              "aparato": {
                "fabricante": "Healthkeep",
                "modelo": "FG2016LB"
              },
              "primeraMedida": "2026-11-01T09:27:38+01:00",
              "ultimaMedida": "2026-11-01T09:27:38+01:00"
            }
          ],
          "pesajes": [
            {
              "id": "mf",
              "fecha": "2025-07-04",
              "bascula": "com.sbs.diet",
              "pesoKg": 72.8
            },
            {
              "id": "p",
              "en": "2026-11-01T09:27:38+01:00",
              "bascula": "com.fitdays.fitdays#FG2016LB",
              "pesoKg": 73.3,
              "grasaPct": 19.8,
              "magraKg": 58.79
            }
          ],
          "cintura": [
            {
              "id": "c",
              "en": "2026-11-01T09:27:38+01:00",
              "cm": 82.5
            }
          ],
          "estatura": [],
          "nutricion": [
            {
              "fecha": "2026-11-01",
              "origen": "MacroFactor",
              "kcal": 2531
            }
          ],
          "actividad": [],
          "sueno": [],
          "fcReposo": [],
          "vfc": []
        }
        """)
    }

    @Test("perfil, estatura, actividad, sueño, FC en reposo y VFC, con sus claves y sin lo que no hay")
    func writesTracking() {
        let morning = HealthFixtures.at(2026, 11, 2, 7, 10)
        let record = HealthRecord(
            profile: HealthProfile(sex: .male, birthDate: day("1985-03-14")),
            height: [HeightMeasurement(id: "e", time: .instant(morning), centimeters: 178)],
            activity: [DailyActivity(date: day("2026-11-01"), steps: 8423, activeKilocalories: 512), DailyActivity(date: day("2026-11-02"), steps: 120)],
            sleep: [
                SleepNight(date: day("2026-11-02"), source: "Apple Watch", start: HealthFixtures.at(2026, 11, 1, 23, 30), end: morning,
                           asleepMinutes: 412, deepMinutes: 58, remMinutes: 95, coreMinutes: 259, awakeMinutes: 21),
                SleepNight(date: day("2026-11-03"), source: "Salud", start: HealthFixtures.at(2026, 11, 2, 23, 0),
                           end: HealthFixtures.at(2026, 11, 3, 7, 0), asleepMinutes: 480),
            ],
            restingHeartRate: [RestingHeartRate(id: "r", time: .instant(morning), beatsPerMinute: 52)],
            heartRateVariability: [DailyHeartRateVariability(date: day("2026-11-02"), milliseconds: 48.3, count: 7)]
        )
        #expect(text(record) == """
        {
          "version": 1,
          "perfil": {
            "sexo": "hombre",
            "nacimiento": "1985-03-14"
          },
          "basculas": [],
          "pesajes": [],
          "cintura": [],
          "estatura": [
            {
              "id": "e",
              "en": "2026-11-02T07:10:00+01:00",
              "cm": 178
            }
          ],
          "nutricion": [],
          "actividad": [
            {
              "fecha": "2026-11-01",
              "pasos": 8423,
              "kcalActivas": 512
            },
            {
              "fecha": "2026-11-02",
              "pasos": 120
            }
          ],
          "sueno": [
            {
              "fecha": "2026-11-02",
              "origen": "Apple Watch",
              "desde": "2026-11-01T23:30:00+01:00",
              "hasta": "2026-11-02T07:10:00+01:00",
              "dormidoMin": 412,
              "profundoMin": 58,
              "remMin": 95,
              "ligeroMin": 259,
              "despiertoMin": 21
            },
            {
              "fecha": "2026-11-03",
              "origen": "Salud",
              "desde": "2026-11-02T23:00:00+01:00",
              "hasta": "2026-11-03T07:00:00+01:00",
              "dormidoMin": 480
            }
          ],
          "fcReposo": [
            {
              "id": "r",
              "en": "2026-11-02T07:10:00+01:00",
              "lpm": 52
            }
          ],
          "vfc": [
            {
              "fecha": "2026-11-02",
              "ms": 48.3,
              "n": 7
            }
          ]
        }
        """)
    }

    @Test("el sexo, en español: hombre, mujer u otro")
    func sex() {
        let texts = BiologicalSex.allCases.map { text(HealthRecord(profile: HealthProfile(sex: $0))) }
        #expect(texts.map { $0.contains("\"sexo\": \"hombre\"") } == [true, false, false])
        #expect(texts.map { $0.contains("\"sexo\": \"mujer\"") } == [false, true, false])
        #expect(texts.map { $0.contains("\"sexo\": \"otro\"") } == [false, false, true])
        for sex in BiologicalSex.allCases {
            let record = HealthRecord(profile: HealthProfile(sex: sex))
            #expect(HealthRecordFormat.record(from: HealthRecordFormat.json(from: record)) == record)
        }
    }

    @Test("sin nada, las colecciones vacías")
    func empty() {
        #expect(text(HealthRecord()) == """
        {
          "version": 1,
          "perfil": {},
          "basculas": [],
          "pesajes": [],
          "cintura": [],
          "estatura": [],
          "nutricion": [],
          "actividad": [],
          "sueno": [],
          "fcReposo": [],
          "vfc": []
        }
        """)
    }

    @Test("un salud.json de antes de #114, sin perfil, estatura, actividad, sueño, FC en reposo ni VFC, se lee sin ellos")
    func readsPreviousFiles() {
        let old = #"{"version":1,"basculas":[],"pesajes":[],"cintura":[{"id":"c","fecha":"2026-11-01","cm":82}],"nutricion":[]}"#
        #expect(HealthRecordFormat.record(from: Data(old.utf8))
            == HealthRecord(waist: [WaistMeasurement(id: "c", time: .day(day("2026-11-01")), centimeters: 82)]))
    }

    @Test("lo escrito se lee igual")
    func roundTrip() {
        let record = HealthFixtures.record
        #expect(HealthRecordFormat.record(from: HealthRecordFormat.json(from: record)) == record)
    }

    @Test("la hora, con la diferencia con UTC de ese momento: verano, invierno y al oeste de UTC")
    func offsets() {
        let summer = HealthRecord(waist: [WaistMeasurement(id: "v", time: .instant(HealthFixtures.at(2026, 7, 1, 8, 5, 9, offset: 7200)), centimeters: 80)])
        #expect(text(summer).contains("\"en\": \"2026-07-01T08:05:09+02:00\""))
        let west = HealthRecord(waist: [WaistMeasurement(id: "w", time: .instant(HealthFixtures.at(2026, 1, 2, 23, 0, offset: -16200)), centimeters: 80)])
        #expect(text(west).contains("\"en\": \"2026-01-02T23:00:00-04:30\""))
        #expect(HealthRecordFormat.record(from: HealthRecordFormat.json(from: west)) == west)
    }

    @Test("lo que no es un salud.json de esta versión no se lee")
    func invalid() {
        #expect(HealthRecordFormat.record(from: Data("no".utf8)) == nil)
        #expect(HealthRecordFormat.record(from: Data(#"{"version":2,"basculas":[],"pesajes":[],"cintura":[],"nutricion":[]}"#.utf8)) == nil)
        #expect(HealthRecordFormat.record(from: Data(#"{"version":1,"basculas":[],"pesajes":[],"cintura":[]}"#.utf8)) == nil)
        #expect(HealthRecordFormat.record(from: Data(#"{"version":1,"basculas":[],"pesajes":[{"id":"p","en":"2026-11-01","bascula":"b"}],"cintura":[],"nutricion":[]}"#.utf8)) == nil,
                "Un momento sin hora no es un momento")
        #expect(HealthRecordFormat.record(from: Data(#"{"version":1,"basculas":[],"pesajes":[{"id":"p","fecha":"2026-11-01","bascula":"b","pesoKg":"73"}],"cintura":[],"nutricion":[]}"#.utf8)) == nil,
                "Un peso que no es un número")
        let base = #""version":1,"basculas":[],"pesajes":[],"cintura":[],"nutricion":[]"#
        for (extra, reason) in [
            (#""perfil":{"sexo":"varón"}"#, "Un sexo que no es de los que dice Salud"),
            (#""perfil":{"nacimiento":"14/03/1985"}"#, "Un nacimiento que no es una fecha"),
            (#""perfil":[]"#, "Un perfil que no es un objeto"),
            (#""estatura":{}"#, "Una colección que no es una lista"),
            (#""actividad":[{"fecha":"2026-11-01","pasos":8423.5}]"#, "Unos pasos que no son enteros"),
            (#""sueno":[{"fecha":"2026-11-02","origen":"x","desde":"2026-11-01","hasta":"2026-11-02T07:00:00+01:00","dormidoMin":400}]"#,
             "Un comienzo sin hora"),
            (#""sueno":[{"fecha":"2026-11-02","origen":"x","desde":"2026-11-01T23:00:00+01:00","hasta":"2026-11-02T07:00:00+01:00"}]"#,
             "Una noche sin lo dormido"),
            (#""fcReposo":[{"id":"r","en":"2026-11-02T07:00:00+01:00"}]"#, "Una FC sin latidos"),
            (#""vfc":[{"fecha":"2026-11-02","ms":48.3}]"#, "Una VFC sin cuántas medidas"),
        ] {
            #expect(HealthRecordFormat.record(from: Data("{\(base),\(extra)}".utf8)) == nil, "\(reason)")
        }
    }
}
