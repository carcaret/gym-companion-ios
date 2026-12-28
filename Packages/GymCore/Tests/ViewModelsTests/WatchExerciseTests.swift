import Application
import Domain
import GymCoreTesting
import Testing
import ViewModels

// En qué ejercicio se está en el reloj, para la pantalla de bloqueo del iPhone (decisión del usuario, 2026-12-28).

@MainActor
@Suite("El reloj dice en qué ejercicio está")
struct WatchExerciseTests {
    private let today = SyncFixtures.today

    private func snapshot(_ ids: [ExerciseID?]) -> WatchSnapshot {
        WatchSnapshot(workout: WatchSnapshot.Workout(date: today, routineName: "Día 1", exercises: ids.map {
            WatchSnapshot.Exercise(id: $0, name: $0?.rawValue ?? "Remo", weight: 60, series: 3, targetReps: 10, skipped: false, best: nil, last: nil)
        }))
    }

    private func said(_ watch: WatchHarness) -> [ExerciseID] { watch.exercisePublisher.exercises.map(\.exercise) }

    @Test("al empezar a medir y al cambiar con la corona o en la lista")
    func changes() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(snapshot(["press", "remo", "curl"]))
        #expect(said(watch).isEmpty, "Sin medir, nada")
        await watch.model.start()
        watch.model.turnCrown(to: 1)
        watch.model.turnCrown(to: 1)
        watch.model.pickExercise(at: 2)
        #expect(said(watch) == ["press", "remo", "curl"])
        #expect(watch.exercisePublisher.exercises.allSatisfy { $0.day == today })
    }

    @Test("mirar otro descansando no cuenta, y cada toque del descanso lo repite")
    func resting() async {
        let watch = await WatchHarness.recording(snapshot(["press", "remo"]), today: today)
        watch.model.tapRest()
        watch.model.turnCrown(to: 1)
        #expect(said(watch) == ["press", "press"])
    }

    @Test("si en el iPhone cambia el que toca en esa posición, lo dice; si no, no")
    func reordered() async {
        let watch = await WatchHarness.recording(snapshot(["press", "remo"]), today: today)
        await watch.model.receive(snapshot(["press", "remo"]))
        await watch.model.receive(snapshot(["remo", "press"]))
        #expect(said(watch) == ["press", "remo"])
    }

    @Test("con un iPhone con la app de antes no dice nada")
    func olderPhone() async {
        let watch = await WatchHarness.recording(snapshot([nil, nil]), today: today)
        watch.model.turnCrown(to: 1)
        #expect(said(watch).isEmpty)
    }
}
