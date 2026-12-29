import Application
import Domain
import GymCoreTesting
import Testing
import ViewModels

// Cambiar en el reloj las reps de una serie (#156, decisión del usuario, 2026-12-29).

@MainActor
@Suite("Cambiar las reps en el reloj")
struct WatchRepsTests {
    private let today = SyncFixtures.today

    private func exercise(_ id: ExerciseID? = "press", _ reps: [Int?]? = [10, 10, 8], skipped: Bool = false,
                          best: WatchSnapshot.Reference? = nil, last: WatchSnapshot.Reference? = nil) -> WatchSnapshot.Exercise {
        WatchSnapshot.Exercise(id: id, name: id?.rawValue ?? "Remo", weight: 60, series: 3, targetReps: 10, todayReps: reps,
                               skipped: skipped, best: best, last: last)
    }

    private func snapshot(_ exercises: WatchSnapshot.Exercise..., routine: String = "Día 1") -> WatchSnapshot {
        WatchSnapshot(workout: WatchSnapshot.Workout(date: today, routineName: routine, exercises: exercises))
    }

    private func reference(_ reps: [Int?], weight: Double = 60) -> WatchSnapshot.Reference {
        WatchSnapshot.Reference(date: today.adding(days: -7), weight: weight, reps: reps)
    }

    private func recording(_ exercises: WatchSnapshot.Exercise...) async -> WatchHarness {
        await WatchHarness.recording(WatchSnapshot(workout: WatchSnapshot.Workout(date: today, routineName: "Día 1", exercises: exercises)), today: today)
    }

    @Test("las casillas enseñan las reps de hoy, aunque las de la mejor sesión sean otras")
    func todayReps() async {
        let watch = await recording(exercise(best: reference([10, 10, 9])))
        #expect(watch.model.exercises[0].seriesReps == ["10", "10", "8"])
        #expect(watch.model.exercises[0].summary == "60 kg · 10·10·8")
        #expect(watch.model.exercises[0].editableSeries == ["Serie 1, 10 repeticiones", "Serie 2, 10 repeticiones", "Serie 3, 8 repeticiones"])
    }

    @Test("tocar una casilla abre su serie; las flechas pasan a las de al lado")
    func opens() async {
        let watch = await recording(exercise(best: reference([10, 9, 8])))
        #expect(watch.model.repsDial == nil)
        watch.model.openReps(series: 1, ofExerciseAt: 0)
        var dial = watch.model.repsDial
        #expect(dial?.exercise == "press")
        #expect(dial?.series == "Serie 2 de 3 · antes 9")
        #expect(dial?.reps == 10)
        #expect(dial?.hasPrevious == true && dial?.hasNext == true)
        watch.model.nextSeries()
        dial = watch.model.repsDial
        #expect(dial?.reps == 8)
        #expect(dial?.hasNext == false)
        watch.model.previousSeries()
        watch.model.previousSeries()
        #expect(watch.model.repsDial?.hasPrevious == false)
    }

    @Test("«antes» es la última vez, y solo si es del peso de hoy")
    func previous() async {
        let watch = await recording(exercise(best: reference([10, 10, 10]), last: reference([10, 9, 8])),
                                    exercise("remo", best: reference([10, 10, 10]), last: reference([12, 12, 12], weight: 50)))
        watch.model.openReps(series: 1, ofExerciseAt: 0)
        #expect(watch.model.repsDial?.series == "Serie 2 de 3 · antes 9")
        watch.model.openReps(series: 1, ofExerciseAt: 1)
        #expect(watch.model.repsDial?.series == "Serie 2 de 3")
    }

    @Test("✓ guarda todas las series cambiadas: se ven al momento y van al iPhone")
    func saves() async {
        let watch = await recording(exercise("remo"), exercise())
        watch.model.openReps(series: 1, ofExerciseAt: 1)
        watch.model.setReps(9)
        watch.model.nextSeries()
        watch.model.setReps(7)
        #expect(watch.repsPublisher.changes.isEmpty)
        watch.model.saveReps()
        #expect(watch.model.repsDial == nil)
        #expect(watch.model.exercises.map(\.seriesReps) == [["10", "10", "8"], ["10", "9", "7"]])
        #expect(watch.repsPublisher.changes == [RepsChange(exercise: "press", day: today, reps: [1: 9, 2: 7], changedAt: watch.clock.now())])
    }

    @Test("✕ no cambia nada, y ✓ sin cambios no manda nada")
    func cancels() async {
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        watch.model.setReps(5)
        watch.model.cancelReps()
        #expect(watch.model.repsDial == nil)
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        #expect(watch.model.repsDial?.reps == 10)
        watch.model.saveReps()
        #expect(watch.model.exercises[0].seriesReps == ["10", "10", "8"])
        #expect(watch.repsPublisher.changes.isEmpty)
    }

    @Test("lo del iPhone de antes del cambio no lo deshace, y se le vuelve a mandar")
    func staleSnapshot() async {
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        watch.model.setReps(9)
        watch.model.saveReps()
        await watch.model.receive(snapshot(exercise(), exercise("remo")))
        #expect(watch.model.exercises[0].seriesReps == ["9", "10", "8"])
        #expect(watch.repsPublisher.changes.count == 2)
        #expect(Set(watch.repsPublisher.changes).count == 1)
    }

    @Test("cuando el iPhone lo devuelve, vuelve a mandar él")
    func confirmed() async {
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        watch.model.setReps(9)
        watch.model.saveReps()
        await watch.model.receive(snapshot(exercise("press", [9, 10, 8])))
        await watch.model.receive(snapshot(exercise("press", [10, 10, 8])))
        #expect(watch.model.exercises[0].seriesReps == ["10", "10", "8"])
        #expect(watch.repsPublisher.changes.count == 1)
    }

    @Test("un segundo cambio parte de lo que se ve")
    func secondChange() async {
        let watch = await recording(exercise())
        for (series, reps) in [(0, 9), (1, 8)] {
            watch.model.openReps(series: series, ofExerciseAt: 0)
            watch.model.setReps(reps)
            watch.model.saveReps()
            watch.advance(.seconds(90))
        }
        #expect(watch.model.exercises[0].seriesReps == ["9", "8", "8"])
        #expect(watch.repsPublisher.changes.map(\.reps) == [[0: 9], [0: 9, 1: 8]])
    }

    @Test("no se cambia un ejercicio saltado, ni con un iPhone con la app de antes")
    func notEditable() async {
        let watch = await recording(exercise(skipped: true), exercise("remo", nil), exercise(nil))
        for index in 0..<3 {
            #expect(watch.model.exercises[index].editableSeries.isEmpty)
            watch.model.openReps(series: 0, ofExerciseAt: index)
            #expect(watch.model.repsDial == nil)
        }
        watch.model.openReps(series: 0, ofExerciseAt: 9)
        #expect(watch.model.repsDial == nil)
    }

    @Test("el dial se cierra si termina el entreno, llega otro o se quita el ejercicio")
    func closes() async {
        for next in [WatchSnapshot(workout: nil), snapshot(exercise(), routine: "Día 2"), snapshot(exercise("remo"))] {
            let watch = await recording(exercise())
            watch.model.openReps(series: 0, ofExerciseAt: 0)
            await watch.model.receive(next)
            #expect(watch.model.repsDial == nil)
        }
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        await watch.model.finish()
        #expect(watch.model.repsDial == nil)
    }

    @Test("con el dial abierto, el iPhone quita una serie: se guarda lo tocado sobre lo que queda")
    func seriesRemovedMeanwhile() async {
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        watch.model.setReps(9)
        await watch.model.receive(snapshot(exercise("press", [10, 11])))
        watch.model.saveReps()
        #expect(watch.model.exercises[0].seriesReps == ["9", "11"])
        #expect(watch.repsPublisher.changes.last?.reps == [0: 9])
    }

    @Test("lo cambiado en un entreno no pasa al siguiente")
    func newWorkout() async {
        let watch = await recording(exercise())
        watch.model.openReps(series: 0, ofExerciseAt: 0)
        watch.model.setReps(9)
        watch.model.saveReps()
        await watch.model.receive(snapshot(exercise(), routine: "Día 2"))
        #expect(watch.model.exercises[0].seriesReps == ["10", "10", "8"])
        #expect(watch.repsPublisher.changes.count == 1)
    }
}

@MainActor
@Suite("Las reps cambiadas en el reloj llegan al iPhone")
struct TodayRepsFromWatchTests {
    private func lifecycle(_ today: TodayHarness) -> AppLifecycle {
        AppLifecycle(app: today.app, sync: SyncModel(repository: today.harness.repository(), app: today.app), today: today.model)
    }

    private func change(_ today: TodayHarness, _ reps: [Int: Int], at milliseconds: Int64 = 1_000) -> RepsChange {
        RepsChange(exercise: today.app.data!.history.session(on: today.today)!.logs[0].exerciseID, day: today.today, reps: reps,
                   changedAt: Moment(millisecondsSinceEpoch: milliseconds))
    }

    @Test("se guardan, y lo que llega desordenado no pisa lo último")
    func applies() async {
        let today = await TodayHarness.started()
        await lifecycle(today).repsChangedOnWatch(change(today, [0: 3], at: 2_000))
        #expect(await today.savedToday?.logs[0].actualReps.first == 3)
        await lifecycle(today).repsChangedOnWatch(change(today, [0: 5], at: 1_000))
        #expect(await today.savedToday?.logs[0].actualReps.first == 3)
        #expect(await today.savedToday?.completed == false)
    }

    @Test("no se lleva por delante lo que se está tecleando")
    func keepsTyping() async {
        let today = await TodayHarness.started()
        today.model.type(.weight, text: "88", at: 0)
        await lifecycle(today).repsChangedOnWatch(change(today, [0: 3]))
        #expect(today.model.typed?.text == "88")
    }

    // La petición de terminar puede adelantarlas.
    @Test("con el entreno ya terminado, se guardan y se suben, y sigue terminado")
    func afterFinishing() async {
        let today = await TodayHarness.make(configured: true)
        await today.start()
        let change = change(today, [0: 3])
        await today.model.finishFromWatch(on: today.today)
        await lifecycle(today).repsChangedOnWatch(change)
        #expect(await today.savedToday?.logs[0].actualReps.first == 3)
        let remote = await today.harness.remote.data?.history.session(on: today.today)
        #expect(remote?.logs[0].actualReps.first == 3)
        #expect(remote?.completed == true)
    }
}
