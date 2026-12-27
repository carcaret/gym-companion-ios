import Application
import Domain
import Synchronization

/// Una hora cualquiera, la de los relojes de los tests mientras no se diga otra.
private let someMoment = Moment(millisecondsSinceEpoch: 1_798_455_600_000)

/// Reloj parado en un día y una hora.
public struct FixedClock: Clock {
    private let day: LocalDate

    public init(_ day: LocalDate) {
        self.day = day
    }

    public func today() -> LocalDate { day }

    public func now() -> Moment { someMoment }
}

/// Reloj que se puede adelantar (el cambio de día) y con la hora aparte.
public final class SettableClock: Clock {
    private let current: Mutex<LocalDate>
    private let currentMoment = Mutex(someMoment)

    public init(_ day: LocalDate) {
        current = Mutex(day)
    }

    public var day: LocalDate {
        get { current.withLock { $0 } }
        set { current.withLock { $0 = newValue } }
    }

    public var moment: Moment {
        get { currentMoment.withLock { $0 } }
        set { currentMoment.withLock { $0 = newValue } }
    }

    public func today() -> LocalDate { day }

    public func now() -> Moment { moment }
}
