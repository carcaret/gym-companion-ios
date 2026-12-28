import Adapters
import Domain
import Foundation
import Testing

@Suite("El descanso que viaja entre el reloj y el iPhone")
struct RestChangeCodingTests {
    private let moment = Moment(millisecondsSinceEpoch: 1_798_455_600_123)

    @Test("llega igual que sale, a la milésima: empezado, parado y con el aviso del reloj")
    func roundTrip() throws {
        let start = RestChange(startedAt: moment, changedAt: moment + .milliseconds(1))
        for change in [start, start.alertedByWatch(), RestChange(startedAt: nil, changedAt: moment)] {
            #expect(try RestChangeCoding.decode(RestChangeCoding.encode(change)) == change)
        }
    }

    // El reloj y el iPhone no se actualizan a la vez: lo que se añada después será opcional.
    @Test("sin lo opcional se lee igual, y lo que no conoce no estorba")
    func optionalFields() throws {
        let stop = #"{"version":1,"changedAt":1798455600123}"#
        #expect(try RestChangeCoding.decode(Data(stop.utf8)) == RestChange(startedAt: nil, changedAt: moment))
        let start = #"{"version":1,"changedAt":1798455600123,"startedAt":1798455600123,"nuevo":{"x":1}}"#
        #expect(try RestChangeCoding.decode(Data(start.utf8)) == RestChange(startedAt: moment, changedAt: moment))
    }

    @Test("una versión que no conoce no se lee")
    func unsupportedVersion() {
        #expect(throws: RestChangeCoding.FormatError.unsupportedVersion(2)) {
            try RestChangeCoding.decode(Data(#"{"version":2,"changedAt":1}"#.utf8))
        }
    }
}
