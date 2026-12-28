#if canImport(AudioToolbox) && os(iOS)
import Application
import AudioToolbox

/// La vibración del iPhone al cumplirse el descanso. Solo con la app abierta: en segundo plano iOS la
/// duerme, y la espera acabaría al volver a ella, cuando ya no viene a cuento.
@MainActor
public final class VibrationRestAlert: RestAlert {
    /// Lo que puede retrasarse sin dejar de servir.
    private static let tolerance: Duration = .seconds(2)
    private var pending: Task<Void, Never>?

    public init() {}

    public func schedule(after delay: Duration) {
        pending?.cancel()
        let deadline = ContinuousClock.now + delay
        pending = Task {
            try? await Task.sleep(until: deadline, clock: .continuous)
            guard !Task.isCancelled, ContinuousClock.now < deadline + Self.tolerance else { return }
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }

    public func cancel() {
        pending?.cancel()
        pending = nil
    }
}
#endif
