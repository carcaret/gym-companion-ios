import Domain
import Foundation

/// Lo que viaja del iPhone al reloj, en JSON versionado: si un día cambia, un reloj con la app
/// vieja no lee mal lo que le llega de una nueva (ni al revés).
public enum WatchSnapshotCoding {
    /// 2: el plan de hoy y las sesiones de referencia en vez de las reps de hoy y las anteriores.
    /// Lo añadido después es opcional, sin cambiar de versión: un reloj con la app de antes no lo
    /// lee, y lo de un iPhone de antes llega sin ello. Son las rutinas para empezar en el reloj
    /// (`start`), por dónde va su rotación (`rotation`), la rutina del entreno (`routineID`), cuál es
    /// cada ejercicio (`id`), los récords (`records`, `completedRecords`) y las reps de hoy (`todayReps`).
    static let currentVersion = 2

    /// Por qué no se puede leer lo recibido.
    public enum FormatError: Error, Hashable {
        case unsupportedVersion(Int)
        case invalidDate(String)
    }

    public static func encode(_ snapshot: WatchSnapshot) throws -> Data {
        try JSONEncoder().encode(Payload(snapshot))
    }

    public static func decode(_ data: Data) throws -> WatchSnapshot {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.version == currentVersion else { throw FormatError.unsupportedVersion(payload.version) }
        return try payload.snapshot()
    }
}

private struct Payload: Codable {
    struct Workout: Codable {
        var date: String
        var routineName: String
        var exercises: [Exercise]
        var routineID: String?
        var routineOrder: [String]?
        var records: Int?
    }

    struct Exercise: Codable {
        var id: String?
        var name: String
        var weight: Double
        var series: Int
        var targetReps: Int
        var todayReps: [Int?]?
        var skipped: Bool
        var best: Reference?
        var last: Reference?
    }

    struct Reference: Codable {
        var date: String
        var weight: Double
        var reps: [Int?]
    }

    struct Start: Codable {
        var date: String
        var routines: [Routine]
        var completedRoutineName: String?
        var completedRecords: Int?
        var rotation: Rotation?
    }

    struct Rotation: Codable {
        var due: String
        /// Por el id de la rutina.
        var lastWorkouts: [String: String]
    }

    struct Routine: Codable {
        var id: String
        var plan: Workout
    }

    var version: Int
    var workout: Workout?
    var start: Start?

    init(_ snapshot: WatchSnapshot) {
        version = WatchSnapshotCoding.currentVersion
        workout = snapshot.workout.map(Workout.init)
        start = snapshot.start.map { start in
            Start(date: start.date.iso, routines: start.routines.map { Routine(id: $0.id.rawValue, plan: Workout($0.plan)) },
                  completedRoutineName: start.completedRoutineName, completedRecords: start.completedRecords,
                  rotation: start.rotation.map(Rotation.init))
        }
    }

    func snapshot() throws -> WatchSnapshot {
        try WatchSnapshot(
            workout: workout.map { try $0.workout() },
            start: start.map { start in
                try WatchSnapshot.Start(date: Self.date(start.date), routines: start.routines.map { routine in
                    try WatchSnapshot.Routine(id: RoutineID(routine.id), plan: routine.plan.workout())
                }, completedRoutineName: start.completedRoutineName, completedRecords: start.completedRecords,
                   rotation: start.rotation.map { try $0.rotation() })
            }
        )
    }

    fileprivate static func date(_ iso: String) throws -> LocalDate {
        guard let date = LocalDate(iso: iso) else { throw WatchSnapshotCoding.FormatError.invalidDate(iso) }
        return date
    }
}

private extension Payload.Workout {
    init(_ workout: WatchSnapshot.Workout) {
        self.init(date: workout.date.iso, routineName: workout.routineName, exercises: workout.exercises.map { exercise in
            Payload.Exercise(id: exercise.id?.rawValue, name: exercise.name, weight: exercise.weight, series: exercise.series, targetReps: exercise.targetReps,
                             todayReps: exercise.todayReps, skipped: exercise.skipped, best: exercise.best.map(Payload.Reference.init), last: exercise.last.map(Payload.Reference.init))
        }, routineID: workout.routineID?.rawValue, routineOrder: workout.routineOrder.map(\.rawValue), records: workout.records)
    }

    func workout() throws -> WatchSnapshot.Workout {
        try WatchSnapshot.Workout(date: Payload.date(date), routineName: routineName, exercises: exercises.map { exercise in
            try WatchSnapshot.Exercise(id: exercise.id.map { ExerciseID($0) }, name: exercise.name, weight: exercise.weight, series: exercise.series, targetReps: exercise.targetReps,
                                       todayReps: exercise.todayReps, skipped: exercise.skipped, best: exercise.best.map { try $0.reference() },
                                       last: exercise.last.map { try $0.reference() })
        }, routineID: routineID.map { RoutineID($0) }, routineOrder: (routineOrder ?? []).map { RoutineID($0) }, records: records ?? 0)
    }
}

private extension Payload.Rotation {
    init(_ rotation: WatchSnapshot.Rotation) {
        self.init(due: rotation.due.rawValue,
                  lastWorkouts: Dictionary(uniqueKeysWithValues: rotation.lastWorkouts.map { ($0.key.rawValue, $0.value.iso) }))
    }

    func rotation() throws -> WatchSnapshot.Rotation {
        try WatchSnapshot.Rotation(due: RoutineID(due),
                                   lastWorkouts: Dictionary(uniqueKeysWithValues: lastWorkouts.map { try (RoutineID($0.key), Payload.date($0.value)) }))
    }
}

private extension Payload.Reference {
    init(_ reference: WatchSnapshot.Reference) {
        self.init(date: reference.date.iso, weight: reference.weight, reps: reference.reps)
    }

    func reference() throws -> WatchSnapshot.Reference {
        try WatchSnapshot.Reference(date: Payload.date(date), weight: weight, reps: reps)
    }
}
