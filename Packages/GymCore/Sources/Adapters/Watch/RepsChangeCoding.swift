import Domain
import Foundation

/// Las reps cambiadas en el reloj que viajan al iPhone, en JSON versionado como el `RestChangeCoding`: los
/// dos no se actualizan a la vez. Lo que se añada, opcional y sin cambiar de versión.
public enum RepsChangeCoding {
    static let currentVersion = 1

    /// Por qué no se puede leer lo recibido.
    public enum FormatError: Error, Hashable {
        case unsupportedVersion(Int)
        case invalidDate(String)
    }

    private struct Payload: Codable {
        struct Series: Codable {
            var index: Int
            var reps: Int
        }

        var version: Int
        var exercise: String
        var day: String
        var series: [Series]
        /// La hora, en milésimas desde 1970.
        var changedAt: Int64
    }

    public static func encode(_ change: RepsChange) throws -> Data {
        try JSONEncoder().encode(Payload(
            version: currentVersion, exercise: change.exercise.rawValue, day: change.day.iso,
            series: change.reps.sorted { $0.key < $1.key }.map { Payload.Series(index: $0.key, reps: $0.value) },
            changedAt: change.changedAt.millisecondsSinceEpoch
        ))
    }

    public static func decode(_ data: Data) throws -> RepsChange {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.version == currentVersion else { throw FormatError.unsupportedVersion(payload.version) }
        guard let day = LocalDate(iso: payload.day) else { throw FormatError.invalidDate(payload.day) }
        return RepsChange(exercise: ExerciseID(payload.exercise), day: day,
                          reps: Dictionary(payload.series.map { ($0.index, $0.reps) }) { _, last in last },
                          changedAt: Moment(millisecondsSinceEpoch: payload.changedAt))
    }
}
