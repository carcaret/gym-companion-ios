import Application
import Domain
import SwiftUI
import ViewModels

/// Lo que enseña el reloj en las capturas del CI: el Día 1 de `DemoData` en curso, como si se
/// acabara de empezar en el iPhone, o, con `-demo-sin-entreno`, sus rutinas para empezar en el
/// reloj. Nunca se usa en el reloj.
@MainActor
struct WatchDemo {
    let recorder = DemoWorkoutRecorder()
    private let snapshot: WatchSnapshot
    /// Cuánto se lleva descansando al arrancar (`-descanso`).
    private let rest: Duration?

    /// `nil` = sin argumentos de demo.
    init?(arguments: [String], today: LocalDate) {
        var data = DemoData.make(today: today)
        if LaunchArgument.demoWithoutWorkout.isPresent(in: arguments) {
            snapshot = data.watchSnapshot(today: today)
            rest = nil
            return
        }
        guard LaunchArgument.demo.isPresent(in: arguments) else { return nil }
        data.startWorkout(routine: data.routines[0].id, on: today)
        snapshot = Self.addingLongExercises(to: data.watchSnapshot(today: today), today: today)
        rest = LaunchArgument.watchRest.value(in: arguments).flatMap { Int($0) }.map { Duration.seconds($0) }
    }

    /// El entreno ya empezado y, si se pide, descansando.
    func play(on model: WatchModel) async {
        await model.receive(snapshot)
        guard snapshot.workout != nil else { return }
        await model.start()
        guard let rest else { return }
        model.tapRest()
        recorder.stop(after: rest)
    }

    /// Detrás de los de `DemoData`, los que cuesta que quepan: nombre de dos líneas, 5 y 6 series,
    /// con «Última» y saltado. Y tres récords, para el resumen.
    private static func addingLongExercises(to snapshot: WatchSnapshot, today: LocalDate) -> WatchSnapshot {
        guard let workout = snapshot.workout else { return snapshot }
        func reference(_ days: Int, _ weight: Double, _ reps: [Int?]) -> WatchSnapshot.Reference {
            WatchSnapshot.Reference(date: today.adding(days: -days), weight: weight, reps: reps)
        }
        let long = [
            WatchSnapshot.Exercise(name: "Press Inclinado en Máquina", weight: 42.5, series: 5, targetReps: 12, todayReps: [12, 12, 11, 10, 10], skipped: false,
                                   best: reference(14, 42.5, [12, 12, 11, 10, 10]), last: reference(7, 42.5, [12, 11, 11, 10, 9])),
            WatchSnapshot.Exercise(name: "Elevaciones Laterales con Polea", weight: 7.5, series: 6, targetReps: 15, todayReps: [15, 15, 14, 13, 12, 12], skipped: true,
                                   best: reference(14, 7.5, [15, 15, 14, 13, 12, 12]), last: reference(7, 7.5, [15, 14, 14, 13, 12, 10])),
        ]
        return WatchSnapshot(workout: WatchSnapshot.Workout(
            date: workout.date, routineName: workout.routineName, exercises: workout.exercises + long,
            routineID: workout.routineID, routineOrder: workout.routineOrder, records: 3
        ))
    }
}

extension View {
    /// En la demo, lo que el simulador del reloj no deja poner desde un test: la letra grande y la
    /// muñeca bajada.
    func watchDemoEnvironment(arguments: [String] = ProcessInfo.processInfo.arguments) -> some View {
        let isDemo = LaunchArgument.demo.isPresent(in: arguments) || LaunchArgument.demoWithoutWorkout.isPresent(in: arguments)
        return self
            .transformEnvironment(\.dynamicTypeSize) { size in
                if isDemo, LaunchArgument.watchLargeText.isPresent(in: arguments) { size = .accessibility1 }
            }
            .transformEnvironment(\.isLuminanceReduced) { isReduced in
                if isDemo, LaunchArgument.watchWristDown.isPresent(in: arguments) { isReduced = true }
            }
    }
}

/// La sesión de entreno de las capturas: empieza en 23:41, con el pulso y las kcal fijos, sin
/// tocar Salud.
@MainActor
final class DemoWorkoutRecorder: WorkoutRecorder {
    var onMetrics: (@MainActor (WorkoutMetrics) -> Void)?
    private var startedAt: ContinuousClock.Instant?
    private var stoppedAt: Duration?

    /// Adelanta el tiempo del entreno y lo para ahí: las capturas del descanso no dependen de lo que
    /// tarde la máquina, tampoco la de mirar otro ejercicio, que duraría 4 segundos.
    func stop(after duration: Duration) {
        stoppedAt = elapsed() + duration
    }

    func start(on day: LocalDate) async throws {
        startedAt = .now
        onMetrics?(WorkoutMetrics(heartRate: 128, activeEnergy: 172, totalEnergy: 221))
    }

    func elapsed() -> Duration {
        if let stoppedAt { return stoppedAt }
        guard let startedAt else { return .zero }
        return .seconds(1421) + startedAt.duration(to: .now)
    }

    func end() async throws -> WorkoutSummary {
        let duration = elapsed()
        startedAt = nil
        stoppedAt = nil
        return WorkoutSummary(duration: duration, activeEnergy: 412, averageHeartRate: 118)
    }
}

/// Sin vibración en las capturas.
@MainActor
final class DemoRestAlert: RestAlert {
    func schedule(after delay: Duration) {}
    func cancel() {}
}
