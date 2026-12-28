/// El descanso que comparten el reloj y el iPhone, visto desde uno de los dos (#141). Lo que se hace aquí
/// devuelve el cambio que hay que mandar al otro; lo que llega de él entra con `apply`. A lo
/// que llega solo contesta el reloj, y una vez, para decir que vibra él (`RestChange.alertedByWatch`).
///
/// Cada uno lo mide con su tiempo (`now`: en el reloj, el del entreno) y con las reglas de `RestTimer`; la
/// hora (`moment`) solo sirve para entenderse con el otro.
public struct SharedRest: Hashable, Sendable {
    private var timer = RestTimer()
    /// El último cambio, de aquí o del otro.
    private var last: RestChange?
    /// La hora de aquí en que empezó lo que cuenta `timer`.
    private var startMoment: Moment?

    public init() {}

    public func state(at now: Duration) -> RestTimer.State { timer.state(at: now) }

    public func isRunning(at now: Duration) -> Bool { timer.isRunning(at: now) }

    /// La hora en que empezó, para quien pinta el tiempo por su cuenta (la pantalla de bloqueo); `nil` a cero.
    public func startedAt(at now: Duration) -> Moment? {
        isRunning(at: now) ? startMoment : nil
    }

    /// Lo que falta para vibrar; `nil` a cero o ya cumplido.
    public func timeToAlert(at now: Duration) -> Duration? {
        guard case .resting(let elapsed) = state(at: now) else { return nil }
        return RestTimer.alertAfter - elapsed
    }

    /// A cero, empieza; contando, se para y vuelve a cero.
    public mutating func tap(at now: Duration, moment: Moment) -> RestChange {
        isRunning(at: now) ? stop(moment: moment) : start(at: now, moment: moment)
    }

    /// Empieza, cuente o no. Con `elapsed`, como si se hubiera empezado hace ese rato.
    public mutating func start(elapsed: Duration = .zero, at now: Duration, moment: Moment) -> RestChange {
        timer.start(at: now - elapsed)
        startMoment = moment - elapsed
        return record(startedAt: startMoment, at: moment)
    }

    public mutating func stop(moment: Moment) -> RestChange {
        timer.stop()
        return record(startedAt: nil, at: moment)
    }

    /// Lo que llega del otro. Devuelve si ha cambiado algo: lo que llega tarde, repetido o anterior al
    /// último cambio se ignora.
    @discardableResult
    public mutating func apply(_ change: RestChange, at now: Duration, moment: Moment) -> Bool {
        guard change.isCurrent(at: moment), last.map(change.supersedes) ?? true else { return false }
        last = change
        if let startedAt = change.startedAt {
            // Con la hora del otro algo por delante, acaba de empezar: nunca un tiempo negativo.
            timer.start(at: now - max(.zero, moment - startedAt))
            startMoment = min(moment, startedAt)
        } else {
            timer.stop()
        }
        return true
    }

    /// Lo que se toca aquí va siempre detrás de lo que ya se veía, aunque el otro tenga la hora algo
    /// por delante: si no, allí se ignoraría.
    private mutating func record(startedAt: Moment?, at moment: Moment) -> RestChange {
        let changedAt = last.map { max(moment, $0.changedAt + .milliseconds(1)) } ?? moment
        let change = RestChange(startedAt: startedAt, changedAt: changedAt)
        last = change
        return change
    }
}
