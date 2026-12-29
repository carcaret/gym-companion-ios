import Adapters
import Domain
import Foundation
import GymCoreTesting
import Testing

@Suite("Las reps cambiadas en el reloj que viajan al iPhone")
struct RepsChangeCodingTests {
    private let change = RepsChange(exercise: "press_banca", day: SyncFixtures.today, reps: [0: 0, 2: 9],
                                    changedAt: Moment(millisecondsSinceEpoch: 1_798_455_600_123))

    @Test("llegan igual que salen, también una serie a 0")
    func roundTrip() throws {
        #expect(try RepsChangeCoding.decode(RepsChangeCoding.encode(change)) == change)
    }

    // El reloj y el iPhone no se actualizan a la vez: lo que se añada después será opcional.
    @Test("lo que no conoce no estorba")
    func unknownFields() throws {
        let json = #"{"version":1,"exercise":"press_banca","day":"\#(SyncFixtures.today.iso)","series":[{"index":0,"reps":0},{"index":2,"reps":9,"peso":60}],"changedAt":1798455600123,"nuevo":1}"#
        #expect(try RepsChangeCoding.decode(Data(json.utf8)) == change)
    }

    @Test("una versión que no conoce o un día que no lo es no se leen")
    func invalid() {
        #expect(throws: RepsChangeCoding.FormatError.unsupportedVersion(2)) {
            try RepsChangeCoding.decode(Data(#"{"version":2,"exercise":"a","day":"2026-12-29","series":[],"changedAt":1}"#.utf8))
        }
        #expect(throws: RepsChangeCoding.FormatError.invalidDate("ayer")) {
            try RepsChangeCoding.decode(Data(#"{"version":1,"exercise":"a","day":"ayer","series":[],"changedAt":1}"#.utf8))
        }
    }
}
