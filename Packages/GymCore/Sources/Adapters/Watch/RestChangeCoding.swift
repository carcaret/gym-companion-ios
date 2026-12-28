import Domain
import Foundation

/// El cambio del descanso que viaja entre el reloj y el iPhone, en JSON versionado como el
/// `WatchSnapshotCoding`: los dos no se actualizan a la vez. Lo que se añada, opcional y sin cambiar de
/// versión.
public enum RestChangeCoding {
    static let currentVersion = 1

    /// Por qué no se puede leer lo recibido.
    public enum FormatError: Error, Hashable {
        case unsupportedVersion(Int)
    }

    private struct Payload: Codable {
        var version: Int
        /// Las horas, en milésimas desde 1970.
        var changedAt: Int64
        var startedAt: Int64?
        var watchAlerts: Bool?
    }

    public static func encode(_ change: RestChange) throws -> Data {
        try JSONEncoder().encode(Payload(
            version: currentVersion, changedAt: change.changedAt.millisecondsSinceEpoch,
            startedAt: change.startedAt?.millisecondsSinceEpoch, watchAlerts: change.watchAlerts ? true : nil
        ))
    }

    public static func decode(_ data: Data) throws -> RestChange {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.version == currentVersion else { throw FormatError.unsupportedVersion(payload.version) }
        return RestChange(startedAt: payload.startedAt.map(Moment.init(millisecondsSinceEpoch:)),
                          changedAt: Moment(millisecondsSinceEpoch: payload.changedAt), watchAlerts: payload.watchAlerts ?? false)
    }
}
