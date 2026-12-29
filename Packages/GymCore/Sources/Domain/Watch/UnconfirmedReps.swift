/// Las reps cambiadas en el reloj que el iPhone aún no ha devuelto (#156). Mientras, el reloj enseña las
/// suyas; en cuanto llega algo que no es lo de antes del cambio, manda el iPhone.
public struct UnconfirmedReps: Hashable, Sendable {
    /// Las del reloj.
    public private(set) var reps: [Int?]
    public private(set) var changedAt: Moment
    /// Las que tenía el iPhone al empezar a cambiarlas.
    private let base: [Int?]
    /// Las guardadas aquí antes que las de ahora: el iPhone puede devolver aún alguna.
    private var superseded: [[Int?]] = []

    public init(base: [Int?], reps: [Int?], changedAt: Moment) {
        self.base = base
        self.reps = reps
        self.changedAt = changedAt
    }

    /// Otro cambio antes de que conteste el iPhone.
    public mutating func change(to reps: [Int?], at moment: Moment) {
        superseded.append(self.reps)
        self.reps = reps
        // Siempre detrás del anterior, aunque se haya atrasado la hora: si no, el iPhone lo ignoraría.
        changedAt = max(moment, changedAt + .milliseconds(1))
    }

    /// Si `received`, lo último del iPhone, es de antes del cambio.
    public func isAwaiting(after received: [Int?]) -> Bool {
        received != reps && (received == base || superseded.contains(received))
    }

    /// Todo lo que cambia respecto a lo que tenía el iPhone, no solo lo último: así da igual que uno de los
    /// envíos se pierda o llegue tarde.
    public func change(of exercise: ExerciseID, on day: LocalDate) -> RepsChange {
        let before = [base] + superseded
        let changed = reps.enumerated().compactMap { series, value -> (Int, Int)? in
            guard let value, before.contains(where: { $0[series] != value }) else { return nil }
            return (series, value)
        }
        return RepsChange(exercise: exercise, day: day, reps: Dictionary(uniqueKeysWithValues: changed), changedAt: changedAt)
    }
}
