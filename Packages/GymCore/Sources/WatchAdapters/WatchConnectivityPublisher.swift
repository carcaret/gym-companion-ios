#if canImport(WatchConnectivity) && os(iOS)
import Adapters
import Application
import Domain
import Foundation
import Synchronization
import WatchConnectivity

/// Envía al reloj lo que tiene que enseñar con `updateApplicationContext`: WatchConnectivity
/// guarda solo lo último y se lo entrega al reloj en cuanto está a tiro. Si la sesión aún no está
/// activa, lo envía al activarse. Y recibe del reloj los días cuyo entreno se ha terminado allí
/// (`finishedOnWatch`), los entrenos empezados allí (`startedOnWatch`), los cambios del descanso
/// (`restOnWatch`), el ejercicio en el que se está (`exerciseOnWatch`) y las reps cambiadas
/// (`repsOnWatch`), también con la app en segundo plano.
public final class WatchConnectivityPublisher: NSObject, WatchPublisher, WCSessionDelegate, @unchecked Sendable {
    /// Lo último que hay que enseñar (WCSession avisa desde una cola suya).
    private let latest = Mutex<WatchSnapshot?>(nil)
    public let finishedOnWatch: AsyncStream<LocalDate>
    private let finishContinuation: AsyncStream<LocalDate>.Continuation
    public let startedOnWatch: AsyncStream<PhoneWorkoutStart>
    private let startContinuation: AsyncStream<PhoneWorkoutStart>.Continuation
    public let restOnWatch: AsyncStream<RestChange>
    private let restContinuation: AsyncStream<RestChange>.Continuation
    public let exerciseOnWatch: AsyncStream<ExerciseOnWatch>
    private let exerciseContinuation: AsyncStream<ExerciseOnWatch>.Continuation
    public let repsOnWatch: AsyncStream<RepsChange>
    private let repsContinuation: AsyncStream<RepsChange>.Continuation

    override public init() {
        (finishedOnWatch, finishContinuation) = AsyncStream.makeStream()
        (startedOnWatch, startContinuation) = AsyncStream.makeStream()
        (restOnWatch, restContinuation) = AsyncStream.makeStream()
        (exerciseOnWatch, exerciseContinuation) = AsyncStream.makeStream()
        (repsOnWatch, repsContinuation) = AsyncStream.makeStream()
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    public func publish(_ snapshot: WatchSnapshot) {
        latest.withLock { $0 = snapshot }
        send()
    }

    /// Pide al reloj que borre de Salud los entrenos de Gym de `day`. `transferUserInfo` guarda
    /// la petición hasta que el reloj la recibe, aunque no esté a tiro.
    func requestWorkoutDeletion(on day: LocalDate) throws {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else {
            HealthLog.logger.error("""
                Borrar \(day.iso, privacy: .public): sin reloj (activada \(session.activationState == .activated), \
                emparejado \(session.isPaired), app instalada \(session.isWatchAppInstalled))
                """)
            throw WatchUnavailable()
        }
        session.transferUserInfo([WatchContext.deleteWorkoutsKey: day.iso])
        HealthLog.logger.notice("Borrar \(day.iso, privacy: .public): pedido al reloj (\(session.outstandingUserInfoTransfers.count) sin entregar)")
    }

    /// Sin reloj emparejado o sin la app del reloj, `updateApplicationContext` falla: no pasa
    /// nada, lo siguiente que se publique lo vuelve a intentar.
    private func send() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              let snapshot = latest.withLock({ $0 }), let data = try? WatchSnapshotCoding.encode(snapshot) else { return }
        try? WCSession.default.updateApplicationContext([WatchContext.snapshotKey: data])
    }

    public func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: (any Error)?) {
        send()
    }

    /// El reloj a tiro: `sendMessage`, que despierta la app.
    public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        receive(message)
    }

    /// El reloj no estaba a tiro: `transferUserInfo`, al volver.
    public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        receive(userInfo)
    }

    private func receive(_ request: [String: Any]) {
        if let iso = request[WatchContext.finishWorkoutKey] as? String, let day = LocalDate(iso: iso) {
            HealthLog.logger.notice("Terminar \(iso, privacy: .public): recibido del reloj")
            finishContinuation.yield(day)
        }
        if let iso = request[WatchContext.startWorkoutKey] as? String, let day = LocalDate(iso: iso),
           let routine = request[WatchContext.startRoutineKey] as? String {
            HealthLog.logger.notice("Empezar \(routine, privacy: .public) \(iso, privacy: .public): recibido del reloj")
            startContinuation.yield(PhoneWorkoutStart(routine: RoutineID(routine), day: day))
        }
        if let change = WatchConnectivityRestPublisher.change(in: request) { restContinuation.yield(change) }
        if let exercise = request[WatchContext.exerciseKey] as? String,
           let day = (request[WatchContext.exerciseDayKey] as? String).flatMap(LocalDate.init(iso:)) {
            exerciseContinuation.yield(ExerciseOnWatch(exercise: ExerciseID(exercise), day: day))
        }
        // Lo que no se puede leer (p. ej. de una versión más nueva de la app) se ignora.
        if let data = request[WatchContext.repsKey] as? Data, let change = try? RepsChangeCoding.decode(data) {
            HealthLog.logger.notice("Reps \(change.exercise.rawValue, privacy: .public): recibidas del reloj")
            repsContinuation.yield(change)
        }
    }

    /// Sin reloj emparejado, con la app del reloj, y con la sesión activa.
    struct WatchUnavailable: Error {}

    public func sessionDidBecomeInactive(_ session: WCSession) {}

    /// Al cambiar de reloj: se activa otra vez para el nuevo.
    public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
#endif
