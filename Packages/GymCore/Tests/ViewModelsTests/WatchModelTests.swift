import Domain
import GymCoreTesting
import Testing
import ViewModels

// La app del reloj como app de entreno (#17, diseño cerrado con el usuario el 2026-10-29): el plan
// de hoy, la mejor sesión reciente y la última, el tiempo, el descanso y la sesión de Salud.

@MainActor
@Suite("Pantalla del reloj")
struct WatchModelTests {
    private let today = LocalDate(year: 2026, month: 10, day: 25)!

    private func exercise(
        _ name: String, weight: Double = 62.5, series: Int = 4, targetReps: Int = 11, skipped: Bool = false,
        best: WatchSnapshot.Reference? = nil, last: WatchSnapshot.Reference? = nil
    ) -> WatchSnapshot.Exercise {
        WatchSnapshot.Exercise(name: name, weight: weight, series: series, targetReps: targetReps, skipped: skipped, best: best, last: last)
    }

    private func workout(_ exercises: [WatchSnapshot.Exercise], routine: String = "Full Body - Día 1", date: LocalDate? = nil) -> WatchSnapshot {
        WatchSnapshot(workout: WatchSnapshot.Workout(date: date ?? today, routineName: routine, exercises: exercises))
    }

    private var threeExercises: WatchSnapshot {
        workout([exercise("Press Banca"), exercise("Sentadilla"), exercise("Remo")])
    }

    private func date(_ iso: String) -> LocalDate {
        LocalDate(iso: iso)!
    }

    // MARK: - Antes de medir

    @Test("hasta recibir algo del iPhone, lo dice")
    func waiting() {
        #expect(WatchHarness(today: today).model.screen == .message("Abre Gym en el iPhone"))
    }

    @Test("sin entreno en curso, pide empezarlo en el iPhone")
    func noWorkout() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(watch.model.screen == .message("Empieza el entreno en el iPhone"))
    }

    @Test("con el entreno en curso en el iPhone, la rutina y cuántos ejercicios, listo para empezar")
    func ready() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        #expect(watch.model.screen == .ready(WatchModel.Ready(routine: "Full Body - Día 1", detail: "3 ejercicios", error: nil, isStarting: false)))
        #expect(watch.recorder.starts == 0)
    }

    @Test("un entreno de otro día (lo último que llegó, quizá de ayer) no se enseña")
    func staleWorkout() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca")], date: today.adding(days: -1)))
        #expect(watch.model.screen == .message("Empieza el entreno en el iPhone"))
    }

    // MARK: - Los ejercicios

    @Test("cada ejercicio con su nombre, su posición y el peso de hoy")
    func exercises() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca"), exercise("Dominadas", weight: 0, series: 3, targetReps: 8)]))
        #expect(watch.model.exercises.map(\.name) == ["Press Banca", "Dominadas"])
        #expect(watch.model.exercises.map(\.position) == ["1/2", "2/2"])
        #expect(watch.model.exercises.map(\.weight) == ["62,5 kg", "Peso corporal"])
    }

    // Sin fechas y solo las sesiones con el peso de hoy (decisión del usuario, 2026-10-30: con un
    // nombre de dos líneas no cabía «Última»). Sin ninguna con ese peso, las objetivo (2026-10-31).

    @Test("la mejor sesión reciente con el peso de hoy: sus reps, junto al peso")
    func best() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca", best: WatchSnapshot.Reference(date: date("2026-10-21"), weight: 62.5, reps: [11, 11, 10, 8]))]))
        let exercise = watch.model.exercises[0]
        #expect(exercise.planReps == "11·11·10·8")
        #expect(exercise.lastReps == nil)
        #expect(exercise.firstTime == nil)
    }

    @Test("la mejor con otro peso (subido en el iPhone): las objetivo en vez de sus reps, y no es la primera vez")
    func bestOtherWeight() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca", best: WatchSnapshot.Reference(date: date("2026-10-21"), weight: 60, reps: [11, 11, 10, 8]))]))
        let exercise = watch.model.exercises[0]
        #expect(exercise.planReps == "11·11·11·11")
        #expect(exercise.firstTime == nil)
    }

    @Test("la última, cuando no es la mejor y tiene el peso de hoy: sus reps")
    func last() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise(
            "Hammer curl", weight: 16,
            best: WatchSnapshot.Reference(date: date("2026-09-21"), weight: 16, reps: [11, 11, 11]),
            last: WatchSnapshot.Reference(date: date("2026-10-21"), weight: 16, reps: [10, nil, 10])
        )]))
        #expect(watch.model.exercises[0].lastReps == "10·—·10")
    }

    @Test("la última con otro peso no se enseña")
    func lastOtherWeight() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise(
            "Hammer curl", weight: 16,
            best: WatchSnapshot.Reference(date: date("2026-09-21"), weight: 16, reps: [11, 11, 11]),
            last: WatchSnapshot.Reference(date: date("2026-10-21"), weight: 12, reps: [10, nil, 10])
        )]))
        #expect(watch.model.exercises[0].lastReps == nil)
    }

    @Test("un ejercicio nunca hecho dice que es la primera vez")
    func firstTime() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca")]))
        #expect(watch.model.exercises[0].firstTime == "Primera vez")
        #expect(watch.model.exercises[0].planReps == "11·11·11·11")
    }

    @Test("un ejercicio saltado hoy se marca")
    func skipped() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise("Press Banca", skipped: true), exercise("Remo")]))
        #expect(watch.model.exercises.map(\.isSkipped) == [true, false])
        // Lo dice con un texto, que también lee VoiceOver: antes solo se veía más apagado (repaso
        // de la HIG, 2026-10-28).
        #expect(watch.model.exercises.map(\.status) == ["Saltado", nil])
    }

    @Test("empieza en el primer ejercicio")
    func startsAtFirst() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        #expect(watch.model.exerciseIndex == 0)
        #expect(watch.model.currentExercise?.name == "Press Banca")
    }

    @Test("un cambio del mismo entreno no mueve de ejercicio")
    func keepsExercise() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.showExercise(at: 2)
        await watch.model.receive(workout([exercise("Press Banca"), exercise("Sentadilla"), exercise("Remo", weight: 70)]))
        #expect(watch.model.exerciseIndex == 2)
    }

    @Test("si el entreno se queda con menos ejercicios, va al último")
    func clampsExercise() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.showExercise(at: 2)
        await watch.model.receive(workout([exercise("Press Banca"), exercise("Sentadilla")]))
        #expect(watch.model.exerciseIndex == 1)
    }

    @Test("un entreno nuevo empieza otra vez en el primer ejercicio")
    func newWorkout() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.showExercise(at: 2)
        await watch.model.receive(workout([exercise("Press Banca"), exercise("Sentadilla"), exercise("Remo")], routine: "Full Body - Día 2"))
        #expect(watch.model.exerciseIndex == 0)
    }

    @Test("después de un rato sin entreno, el siguiente empieza en el primer ejercicio")
    func afterNoWorkout() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.showExercise(at: 2)
        await watch.model.receive(WatchSnapshot(workout: nil))
        await watch.model.receive(threeExercises)
        #expect(watch.model.exerciseIndex == 0)
    }

    @Test("la corona cambia de ejercicio sin salirse de los que hay")
    func crown() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.showExercise(at: 1)
        #expect(watch.model.currentExercise?.name == "Sentadilla")
        watch.model.showExercise(at: 5)
        #expect(watch.model.exerciseIndex == 2)
        watch.model.showExercise(at: -1)
        #expect(watch.model.exerciseIndex == 0)
    }

    // MARK: - Medir el entreno

    @Test("empezar mide la sesión y enseña la página del entreno")
    func start() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        #expect(watch.recorder.starts == 1)
        // Marcado con el día, para que borrar la sesión en el Historial lo borre de Fitness.
        #expect(watch.recorder.days == [today])
        #expect(watch.model.screen == .workout)
        #expect(watch.model.tab == .workout)
    }

    @Test("si no se puede empezar a medir, lo dice y se puede volver a intentar")
    func startFails() async {
        let watch = WatchHarness(today: today)
        watch.recorder.failsToStart = true
        await watch.model.receive(threeExercises)
        await watch.model.start()
        guard case .ready(let ready) = watch.model.screen else { Issue.record("no está listo"); return }
        #expect(ready.error == "No se ha podido empezar a medir. Mira los permisos de Salud en el iPhone.")
        watch.recorder.failsToStart = false
        await watch.model.start()
        #expect(watch.model.screen == .workout)
    }

    @Test("empezar otra vez mientras mide no hace nada")
    func startTwice() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        await watch.model.start()
        #expect(watch.recorder.starts == 1)
    }

    @Test("el iPhone puede abrir el reloj antes de que llegue el entreno: lo viejo que llega al abrir no lo termina")
    func launchedBeforeSnapshot() async {
        let watch = WatchHarness(today: today)
        await watch.model.start()
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(watch.model.screen == .workout)
        await watch.model.receive(threeExercises)
        #expect(watch.model.currentExercise?.name == "Press Banca")
        #expect(watch.recorder.ends == 0)
    }

    @Test("el tiempo es el de la sesión de Salud")
    func elapsed() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(1421)
        #expect(watch.model.time.elapsed == "23:41")
    }

    @Test("lo que mide Salud: el pulso y las kcal, desde cero en cada entreno")
    func metrics() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        #expect(watch.model.metrics == WatchModel.Metrics(heartRate: "—", activeEnergy: "0", totalEnergy: "0"))
        watch.recorder.emit(WorkoutMetrics(heartRate: 127.6, activeEnergy: 171.5, totalEnergy: 221))
        #expect(watch.model.metrics == WatchModel.Metrics(heartRate: "128", activeEnergy: "172", totalEnergy: "221"))
    }

    @Test("la medida que llega mientras arranca la sesión no se pierde")
    func metricsWhileStarting() async {
        let watch = WatchHarness(today: today)
        watch.recorder.metricsOnStart = WorkoutMetrics(heartRate: 90, activeEnergy: 1, totalEnergy: 2)
        await watch.model.receive(threeExercises)
        await watch.model.start()
        #expect(watch.model.metrics.heartRate == "90")
    }

    // MARK: - El descanso

    @Test("sin tocar, el descanso está a cero y dice que se toque")
    func restIdle() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        let time = watch.model.time
        #expect(time.restPhase == .idle)
        #expect(time.rest == "0:00")
        #expect(time.restLabel == "toca para descansar")
    }

    @Test("un toque empieza el descanso y programa la vibración a 1:30")
    func restStarts() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        watch.model.tapRest()
        watch.recorder.elapsedTime = .seconds(645)
        let time = watch.model.time
        #expect(time.restPhase == .resting)
        #expect(time.rest == "0:45")
        #expect(time.restLabel == "Descanso")
        #expect(time.restProgress == 0.5)
        #expect(watch.alert.scheduled == [.seconds(90)])
    }

    @Test("cumplido, sigue contando y dice a por la siguiente")
    func restOverdue() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        watch.model.tapRest()
        watch.recorder.elapsedTime = .seconds(700)
        let time = watch.model.time
        #expect(time.restPhase == .overdue)
        #expect(time.rest == "1:40")
        #expect(time.restLabel == "A por la siguiente")
        #expect(time.restProgress == 1)
    }

    @Test("a 2:30 vuelve solo a cero")
    func restResets() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        watch.model.tapRest()
        watch.recorder.elapsedTime = .seconds(750)
        #expect(watch.model.time.restPhase == .idle)
    }

    @Test("un toque mientras cuenta lo para, lo deja a cero y quita la vibración")
    func restStops() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.elapsedTime = .seconds(600)
        watch.model.tapRest()
        watch.recorder.elapsedTime = .seconds(630)
        watch.model.tapRest()
        #expect(watch.model.time.restPhase == .idle)
        #expect(watch.alert.cancellations == 1)
        #expect(watch.alert.scheduled.count == 1)
    }

    @Test("sin medir, tocar el tiempo no hace nada")
    func restWithoutRecording() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.tapRest()
        #expect(watch.alert.scheduled.isEmpty)
    }

    // MARK: - Mirar otro ejercicio en el descanso (#132)

    /// Midiendo desde hace 10 minutos, en el segundo ejercicio y descansando.
    private func resting() async -> WatchHarness {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.showExercise(at: 1)
        watch.recorder.elapsedTime = .seconds(600)
        watch.model.tapRest()
        return watch
    }

    @Test("descansando, la corona enseña otro ejercicio sin cambiar el que se está haciendo")
    func peek() async {
        let watch = await resting()
        watch.model.turnCrown(to: 2)
        #expect(watch.model.visibleExerciseIndex == 2)
        #expect(watch.model.exerciseIndex == 1)
        #expect(watch.model.currentExercise?.name == "Sentadilla")
    }

    @Test("a los 4 segundos sin tocar la corona vuelve el suyo")
    func peekExpires() async {
        let watch = await resting()
        watch.recorder.elapsedTime = .seconds(610)
        watch.model.turnCrown(to: 2)
        watch.recorder.elapsedTime = .seconds(613)
        watch.model.turnCrown(to: 0)
        watch.recorder.elapsedTime = .seconds(616)
        #expect(watch.model.visibleExerciseIndex == 0)
        watch.recorder.elapsedTime = .seconds(617)
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    @Test("volver al suyo con la corona es dejar de mirar")
    func peekBack() async {
        let watch = await resting()
        watch.model.turnCrown(to: 2)
        watch.model.turnCrown(to: 1)
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    @Test("terminar el descanso deja de mirar en el momento")
    func peekEndsWithTap() async {
        let watch = await resting()
        watch.model.turnCrown(to: 2)
        watch.model.tapRest()
        #expect(watch.model.visibleExerciseIndex == 1)
        // Tampoco vuelve si se descansa otra vez antes de los 4 segundos.
        watch.model.tapRest()
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    @Test("el descanso que acaba solo, a 2:30, también")
    func peekEndsWithReset() async {
        let watch = await resting()
        watch.recorder.elapsedTime = .seconds(749)
        watch.model.turnCrown(to: 2)
        #expect(watch.model.visibleExerciseIndex == 2)
        watch.recorder.elapsedTime = .seconds(750)
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    @Test("sin salirse de los que hay, tampoco si el entreno se queda con menos")
    func peekClamps() async {
        let watch = await resting()
        watch.model.turnCrown(to: 9)
        #expect(watch.model.visibleExerciseIndex == 2)
        await watch.model.receive(workout([exercise("Press Banca"), exercise("Sentadilla")]))
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    @Test("si la lista se queda en otro al acabar el descanso, es el que se hace")
    func crownWithoutRest() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.turnCrown(to: 2)
        #expect(watch.model.exerciseIndex == 2)
        watch.recorder.elapsedTime = .seconds(10)
        #expect(watch.model.visibleExerciseIndex == 2)
    }

    // MARK: - Deslizar entre ejercicios

    @Test("durante la serie, deslizar pasa al siguiente o al anterior, sin salirse de los que hay")
    func swipeExercise() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.swipeExercise(horizontal: 0, vertical: 60)
        #expect(watch.model.exerciseIndex == 0)
        watch.model.swipeExercise(horizontal: 0, vertical: -60)
        #expect(watch.model.exerciseIndex == 1)
        watch.model.swipeExercise(horizontal: 60, vertical: 0)
        #expect(watch.model.exerciseIndex == 1)
        watch.model.swipeExercise(horizontal: 0, vertical: -60)
        watch.model.swipeExercise(horizontal: 0, vertical: -60)
        #expect(watch.model.exerciseIndex == 2)
    }

    @Test("descansando, deslizar no cambia el que se está haciendo")
    func swipeWhileResting() async {
        let watch = await resting()
        watch.model.swipeExercise(horizontal: 0, vertical: -60)
        #expect(watch.model.exerciseIndex == 1)
        #expect(watch.model.visibleExerciseIndex == 1)
    }

    // MARK: - La lista de ejercicios (#132)

    @Test("tocar uno de la lista salta a él y la cierra")
    func pickExercise() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.openExerciseList()
        #expect(watch.model.isExerciseListPresented)
        watch.model.pickExercise(at: 2)
        #expect(watch.model.exerciseIndex == 2)
        #expect(!watch.model.isExerciseListPresented)
    }

    @Test("cerrarla sin tocar ninguno deja el que estaba")
    func closeExerciseList() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.showExercise(at: 1)
        watch.model.openExerciseList()
        watch.model.closeExerciseList()
        #expect(watch.model.exerciseIndex == 1)
        #expect(!watch.model.isExerciseListPresented)
    }

    @Test("con el entreno cambiado por otro, o terminado en el iPhone, la lista se cierra")
    func exerciseListCloses() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.openExerciseList()
        await watch.model.receive(workout([exercise("Remo")], routine: "Full Body - Día 2"))
        #expect(!watch.model.isExerciseListPresented)
        watch.model.openExerciseList()
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(!watch.model.isExerciseListPresented)
    }

    // MARK: - La tarjeta (#132)

    @Test("una casilla por serie, el resumen de la lista y lo que lee VoiceOver")
    func card() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(workout([exercise(
            "Press Banca", weight: 60, series: 3,
            best: WatchSnapshot.Reference(date: date("2026-10-14"), weight: 60, reps: [10, 10, 8]),
            last: WatchSnapshot.Reference(date: date("2026-10-21"), weight: 60, reps: [10, 9, 8])
        )]))
        let exercise = watch.model.exercises[0]
        #expect(exercise.seriesReps == ["10", "10", "8"])
        #expect(exercise.summary == "60 kg · 10·10·8")
        #expect(exercise.spokenPosition == "Ejercicio 1 de 1")
        #expect(exercise.spokenReps == "10, 10 y 8 repeticiones")
        #expect(exercise.spokenLastReps == "10, 9 y 8 repeticiones")
    }

    @Test("el color es el de la rutina del entreno; de un iPhone con la app de antes, ninguno")
    func tint() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(WatchSnapshot(workout: WatchSnapshot.Workout(
            date: today, routineName: "Espalda", exercises: [exercise("Remo")], routineID: "ESPALDA", routineOrder: ["PECHO", "ESPALDA"]
        )))
        #expect(watch.model.workoutTint == .day2)
        guard case .ready(let ready) = watch.model.screen else { Issue.record("no está listo"); return }
        #expect(ready.tint == .day2)
        await watch.model.receive(threeExercises)
        #expect(watch.model.workoutTint == nil)
    }

    @Test("tocar el tiempo dice qué hace")
    func restHint() async {
        let watch = await resting()
        #expect(watch.model.time.restHint == "Termina el descanso")
        watch.model.tapRest()
        #expect(watch.model.time.restHint == "Empieza el descanso")
    }

    // MARK: - Terminar

    @Test("terminar deja de medir, quita la vibración pendiente y enseña el resumen")
    func finish() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.tapRest()
        await watch.model.finish()
        #expect(watch.recorder.ends == 1)
        #expect(watch.alert.cancellations == 1)
        #expect(watch.model.screen == .summary(WatchModel.Summary(
            routine: "Día 1", tint: nil, duration: "50:00", measured: "412 kcal · 118 ppm", records: nil
        )))
    }

    private func withRecords(_ records: Int) -> WatchSnapshot {
        WatchSnapshot(workout: WatchSnapshot.Workout(
            date: today, routineName: "Full Body - Día 2", exercises: [exercise("Remo")],
            routineID: "DIA2", routineOrder: ["DIA1", "DIA2"], records: records
        ))
    }

    private func completed(on day: LocalDate, records: Int?) -> WatchSnapshot {
        WatchSnapshot(workout: nil, start: WatchSnapshot.Start(
            date: day, routines: [], completedRoutineName: "Full Body - Día 2", completedRecords: records
        ))
    }

    private func summary(_ watch: WatchHarness) throws -> WatchModel.Summary {
        guard case .summary(let summary) = watch.model.screen else { throw MissingSummary() }
        return summary
    }

    private struct MissingSummary: Error {}

    @Test("el resumen lleva el día, su color y los récords que se llevaban")
    func summaryWithRecords() async throws {
        let watch = await WatchHarness.recording(withRecords(1), today: today)
        await watch.model.receive(withRecords(3))
        watch.model.requestFinish()
        await watch.model.confirmFinish()
        let summary = try summary(watch)
        #expect(summary.routine == "Día 2")
        #expect(summary.tint == .day2)
        #expect(summary.records == "3 récords")
    }

    @Test("terminado en el iPhone, el mismo día y color, con los récords que diga al terminarlo")
    func summaryFinishedOnPhone() async throws {
        let watch = await WatchHarness.recording(withRecords(1), today: today)
        await watch.model.receive(completed(on: today, records: 2))
        let summary = try summary(watch)
        #expect(summary.routine == "Día 2")
        #expect(summary.tint == .day2)
        #expect(summary.records == "2 récords")
    }

    @Test("sin los récords del iPhone al terminar, o si son de otro día, los últimos que mandó")
    func summaryWithoutCompletedRecords() async throws {
        for snapshot in [completed(on: today, records: nil), completed(on: date("2026-10-24"), records: 5)] {
            let watch = await WatchHarness.recording(withRecords(1), today: today)
            await watch.model.receive(snapshot)
            #expect(try summary(watch).records == "1 récord")
        }
    }

    @Test("los récords de un entreno no pasan al siguiente")
    func recordsAreReset() async throws {
        let watch = await WatchHarness.recording(withRecords(3), today: today)
        await watch.model.receive(WatchSnapshot(workout: nil))
        await watch.model.start()
        await watch.model.finish()
        let summary = try summary(watch)
        #expect(summary.records == nil)
        #expect(summary.routine == nil)
    }

    @Test("«Terminar» pregunta antes y no termina hasta confirmar")
    func asksBeforeFinishing() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.requestFinish()
        #expect(watch.model.isFinishPromptPresented)
        #expect(watch.recorder.ends == 0)
        await watch.model.confirmFinish()
        #expect(!watch.model.isFinishPromptPresented)
        #expect(watch.recorder.ends == 1)
        guard case .summary = watch.model.screen else { Issue.record("sin resumen"); return }
    }

    @Test("terminar en el reloj pide al iPhone que termine el entreno de ese día")
    func finishesOnPhone() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.requestFinish()
        await watch.model.confirmFinish()
        #expect(watch.phone.requests == [today])
    }

    @Test("cancelar no pide nada al iPhone")
    func cancelDoesNotFinishOnPhone() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.requestFinish()
        watch.model.cancelFinish()
        #expect(watch.phone.requests.isEmpty)
    }

    @Test("lo terminado en el iPhone no se le vuelve a pedir")
    func finishedOnPhoneDoesNotEcho() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(watch.recorder.ends == 1)
        #expect(watch.phone.requests.isEmpty)
    }

    @Test("cancelar sigue midiendo")
    func cancelFinish() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.requestFinish()
        watch.model.cancelFinish()
        #expect(!watch.model.isFinishPromptPresented)
        #expect(watch.recorder.ends == 0)
        #expect(watch.model.screen == .workout)
    }

    @Test("sin medir, «Terminar» no pregunta")
    func noPromptWithoutRecording() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        watch.model.requestFinish()
        #expect(!watch.model.isFinishPromptPresented)
    }

    @Test("terminado en el iPhone con la pregunta abierta: termina sin preguntar y la cierra")
    func finishedOnPhoneWhileAsking() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.requestFinish()
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(!watch.model.isFinishPromptPresented)
        #expect(watch.recorder.ends == 1)
    }

    @Test("el entreno terminado en el iPhone termina también el del reloj")
    func finishedOnPhone() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        await watch.model.receive(WatchSnapshot(workout: nil))
        #expect(watch.recorder.ends == 1)
        guard case .summary = watch.model.screen else { Issue.record("sin resumen"); return }
    }

    @Test("si no se puede guardar, vuelve a la pantalla de empezar")
    func finishFails() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.recorder.failsToEnd = true
        await watch.model.finish()
        guard case .ready = watch.model.screen else { Issue.record("no está listo"); return }
    }

    @Test("sin medir, terminar no hace nada")
    func finishWithoutRecording() async {
        let watch = WatchHarness(today: today)
        await watch.model.receive(threeExercises)
        await watch.model.finish()
        #expect(watch.recorder.ends == 0)
    }

    @Test("«Listo» vuelve a la pantalla de empezar mientras el entreno siga abierto en el iPhone")
    func dismissSummary() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        watch.model.tab = .controls
        await watch.model.finish()
        watch.model.dismissSummary()
        guard case .ready = watch.model.screen else { Issue.record("no está listo"); return }
        await watch.model.start()
        #expect(watch.model.tab == .workout)
        #expect(watch.recorder.starts == 2)
    }

    @Test("«Listo» con el entreno ya terminado en el iPhone pide empezar otro")
    func dismissAfterPhone() async {
        let watch = await WatchHarness.recording(threeExercises, today: today)
        await watch.model.receive(WatchSnapshot(workout: nil))
        watch.model.dismissSummary()
        #expect(watch.model.screen == .message("Empieza el entreno en el iPhone"))
    }
}
