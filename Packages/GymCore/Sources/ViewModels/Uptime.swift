/// Un tiempo que solo avanza, también con el iPhone bloqueado: la hora del sistema puede cambiar. Con él se
/// cuentan el entreno (`TodayModel`) y el descanso (`RestModel`).
enum Uptime {
    /// Lo que ha pasado desde esta llamada.
    static func sinceNow() -> @MainActor () -> Duration {
        let start = ContinuousClock.now
        return { start.duration(to: .now) }
    }
}
