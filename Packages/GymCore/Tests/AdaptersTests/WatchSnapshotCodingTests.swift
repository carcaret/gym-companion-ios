import Adapters
import Domain
import Foundation
import Testing

@Suite("Lo que viaja al reloj")
struct WatchSnapshotCodingTests {
    private let workout = WatchSnapshot(workout: WatchSnapshot.Workout(
        date: LocalDate(year: 2026, month: 10, day: 25)!,
        routineName: "Full Body - Día 1",
        exercises: [
            WatchSnapshot.Exercise(
                id: "press_banca", name: "Press Banca", weight: 62.5, series: 4, targetReps: 11, todayReps: [12, nil, 11, 10], skipped: false,
                best: WatchSnapshot.Reference(date: LocalDate(year: 2026, month: 10, day: 21)!, weight: 62.5, reps: [12, nil, 11, 10]),
                last: WatchSnapshot.Reference(date: LocalDate(year: 2026, month: 10, day: 23)!, weight: 60, reps: [10, 10, 10, 10])
            ),
            WatchSnapshot.Exercise(name: "Dominadas", weight: 0, series: 3, targetReps: 8, skipped: true, best: nil, last: nil),
        ]
    ))

    @Test("el entreno en curso llega igual que sale")
    func roundTrip() throws {
        #expect(try WatchSnapshotCoding.decode(WatchSnapshotCoding.encode(workout)) == workout)
    }

    @Test("sin entreno en curso, también")
    func roundTripWithoutWorkout() throws {
        let none = WatchSnapshot(workout: nil)
        #expect(try WatchSnapshotCoding.decode(WatchSnapshotCoding.encode(none)) == none)
    }

    @Test("sin entreno, las rutinas para empezar en el reloj llegan igual que salen")
    func roundTripStart() throws {
        let routines = WatchSnapshot(workout: nil, start: WatchSnapshot.Start(
            date: LocalDate(year: 2026, month: 10, day: 25)!,
            routines: [
                WatchSnapshot.Routine(id: "DIA1", plan: try #require(workout.workout)),
                WatchSnapshot.Routine(id: "DIA2", plan: WatchSnapshot.Workout(date: LocalDate(year: 2026, month: 10, day: 25)!, routineName: "Día 2", exercises: [])),
            ],
            completedRoutineName: "Día 3"
        ))
        #expect(try WatchSnapshotCoding.decode(WatchSnapshotCoding.encode(routines)) == routines)
    }

    // Las rutinas se añadieron sin cambiar de versión: el reloj y el iPhone no se actualizan a la
    // vez, y lo de uno de antes se tiene que seguir leyendo.
    @Test("lo de un iPhone de antes, sin las rutinas, se lee igual")
    func withoutStart() throws {
        let json = #"{"version":2,"workout":null}"#
        #expect(try WatchSnapshotCoding.decode(Data(json.utf8)) == WatchSnapshot(workout: nil))
    }

    // Lo mismo con lo del rediseño (#132): la rutina del entreno (su color), la que toca y cuándo se
    // hizo cada una.
    private var redesigned: WatchSnapshot {
        let day = LocalDate(year: 2026, month: 12, day: 27)!
        let plan = WatchSnapshot.Workout(date: day, routineName: "Día 1", exercises: [], routineID: "DIA1", routineOrder: ["DIA1", "DIA2"], records: 3)
        return WatchSnapshot(workout: plan, start: WatchSnapshot.Start(
            date: day, routines: [WatchSnapshot.Routine(id: "DIA1", plan: plan)], completedRoutineName: "Día 1", completedRecords: 2,
            rotation: WatchSnapshot.Rotation(due: "DIA1", lastWorkouts: ["DIA2": LocalDate(year: 2026, month: 12, day: 22)!])
        ))
    }

    @Test("la rutina del entreno, la que toca, cuándo se hizo cada una y los récords llegan igual que salen")
    func roundTripRotation() throws {
        #expect(try WatchSnapshotCoding.decode(WatchSnapshotCoding.encode(redesigned)) == redesigned)
    }

    @Test("lo de un iPhone de antes, sin la rutina que toca, la del entreno ni los récords, se lee igual")
    func withoutRotation() throws {
        let plan = #"{"date":"2026-12-27","routineName":"Día 1","exercises":[]}"#
        let json = #"{"version":2,"workout":\#(plan),"start":{"date":"2026-12-27","routines":[{"id":"DIA1","plan":\#(plan)}]}}"#
        let snapshot = try WatchSnapshotCoding.decode(Data(json.utf8))
        #expect(snapshot.start?.routines.map(\.id) == ["DIA1"])
        #expect(snapshot.start?.rotation == nil)
        #expect(snapshot.workout?.routineID == nil)
        #expect(snapshot.workout?.routineOrder == [])
        #expect(snapshot.workout?.records == 0)
        #expect(snapshot.start?.completedRecords == nil)
    }

    /// Lo que lee un reloj con la app de antes del rediseño: sus campos, sin los nuevos.
    private struct OldPayload: Decodable {
        struct Workout: Decodable {
            struct Exercise: Decodable {}
            var date: String
            var routineName: String
            var exercises: [Exercise]
        }

        struct Start: Decodable {
            struct Routine: Decodable {
                var id: String
                var plan: Workout
            }

            var date: String
            var routines: [Routine]
            var completedRoutineName: String?
        }

        var version: Int
        var workout: Workout?
        var start: Start?
    }

    @Test("un reloj con la app de antes lee lo de un iPhone nuevo: la misma versión y sus campos de siempre")
    func readByOldWatch() throws {
        let old = try JSONDecoder().decode(OldPayload.self, from: WatchSnapshotCoding.encode(redesigned))
        #expect(old.version == 2)
        #expect(old.workout?.routineName == "Día 1")
        #expect(old.start?.routines.map(\.id) == ["DIA1"])
        #expect(old.start?.routines.first?.plan.date == "2026-12-27")
    }

    @Test("lleva versión y las fechas como YYYY-MM-DD")
    func format() throws {
        let json = try #require(String(data: WatchSnapshotCoding.encode(workout), encoding: .utf8))
        #expect(json.contains(#""version":2"#))
        #expect(json.contains(#""date":"2026-10-21""#))
    }

    @Test("una versión que no conoce no se lee (tampoco la 1, de antes de la app de entreno)")
    func unsupportedVersion() {
        #expect(throws: WatchSnapshotCoding.FormatError.unsupportedVersion(1)) {
            try WatchSnapshotCoding.decode(Data(#"{"version":1}"#.utf8))
        }
        #expect(throws: WatchSnapshotCoding.FormatError.unsupportedVersion(3)) {
            try WatchSnapshotCoding.decode(Data(#"{"version":3}"#.utf8))
        }
    }

    @Test("una fecha que no es válida no se lee")
    func invalidDate() {
        let json = #"{"version":2,"workout":{"date":"2026-13-01","routineName":"X","exercises":[]}}"#
        #expect(throws: WatchSnapshotCoding.FormatError.invalidDate("2026-13-01")) {
            try WatchSnapshotCoding.decode(Data(json.utf8))
        }
    }
}
