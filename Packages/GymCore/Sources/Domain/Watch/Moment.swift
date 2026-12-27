/// Una hora, a la milésima, la misma en todos los aparatos (sin zona horaria): lo que se mandan el reloj
/// y el iPhone para hablar del mismo instante, porque el tiempo de cada uno empieza a contar cuando
/// quiere. En milésimas enteras para que llegue igual que sale.
public struct Moment: Codable, Hashable, Comparable, Sendable {
    /// `Int64` y no `Int`, que en algunos relojes es de 32 bits y no llega.
    public let millisecondsSinceEpoch: Int64

    public init(millisecondsSinceEpoch: Int64) {
        self.millisecondsSinceEpoch = millisecondsSinceEpoch
    }

    public static func < (lhs: Moment, rhs: Moment) -> Bool {
        lhs.millisecondsSinceEpoch < rhs.millisecondsSinceEpoch
    }

    public static func + (moment: Moment, duration: Duration) -> Moment {
        Moment(millisecondsSinceEpoch: moment.millisecondsSinceEpoch + Int64((duration / .milliseconds(1)).rounded()))
    }

    public static func += (moment: inout Moment, duration: Duration) {
        moment = moment + duration
    }

    public static func - (moment: Moment, duration: Duration) -> Moment {
        moment + (.zero - duration)
    }

    /// Lo que va de `rhs` a `lhs`; negativo si `lhs` es antes.
    public static func - (lhs: Moment, rhs: Moment) -> Duration {
        .milliseconds(lhs.millisecondsSinceEpoch - rhs.millisecondsSinceEpoch)
    }
}
