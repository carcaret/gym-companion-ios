import Application
import Domain
import Observation
import Presentation

/// La app del reloj: la app de entreno. Con el entreno en curso que llega del iPhone (`receive`),
/// mide la sesión en Salud (`WorkoutRecorder`) y enseña el tiempo, el descanso y el ejercicio que
/// se elige deslizando el dedo o en la lista. Descansando, la corona solo mira otro ejercicio
/// (`ExercisePeek`). El reloj no hace nada por su cuenta: ni avanza de ejercicio ni sigue lo
/// que se apunta en el iPhone; las reps, sí, se pueden cambiar aquí (`WatchModel+Reps`). Al iPhone le dice en cuál está, para la pantalla de bloqueo. Un entreno de otro día ya no está en curso. Sin entreno, enseña las
/// rutinas: elegir una y «Empezar» mide en seguida y pide al iPhone que la empiece. Empezar o
/// terminar en uno de los dos lo hace en el otro, y el descanso es el mismo (`SharedRest`).
@MainActor
@Observable
public final class WatchModel {
    private enum Phase: Hashable {
        case idle, starting, recording, ending
        case summary(Summary)
    }

    private struct WorkoutKey: Hashable {
        let date: LocalDate
        let routineName: String
    }

    public private(set) var exercises: [Exercise] = []
    /// El ejercicio en el que se está, por posición.
    public private(set) var exerciseIndex = 0
    /// El color de la rutina del entreno.
    public private(set) var workoutTint: RoutineTint?
    /// La lista con todos los ejercicios del entreno.
    public private(set) var isExerciseListPresented = false
    public var tab: Tab = .workout
    /// La pregunta de «Terminar».
    public private(set) var isFinishPromptPresented = false
    /// La rutina elegida en la lista, la de la pantalla de «Empezar».
    public private(set) var chosenRoutine: RoutineID?
    /// La alerta de sustituir el entreno de hoy, ya terminado.
    public private(set) var replacePrompt: ReplacePrompt?
    public private(set) var metrics = Metrics(WorkoutMetrics())

    private var phase: Phase = .idle
    /// Hasta recibir algo del iPhone.
    private var waiting = true
    /// Qué entreno se ve: si cambia, se vuelve al primer ejercicio.
    private var shownWorkout: WorkoutKey?
    /// El entreno que se ve, como llegó del iPhone.
    var workout: WatchSnapshot.Workout?
    /// Las reps cambiadas aquí que el iPhone aún no ha devuelto.
    var unconfirmedReps: [ExerciseID: UnconfirmedReps] = [:]
    /// Las que se están cambiando en el dial, y de qué ejercicio.
    var editedReps: (exercise: ExerciseID, draft: RepsDraft)?
    /// Los récords que lleva, según lo último del iPhone.
    private var records = 0
    private var startError: String?
    private var rest = SharedRest()
    /// Lo último del descanso del iPhone, si llega sin estar midiendo: cuenta si se empieza a medir
    /// antes de que acabe.
    private var restBeforeRecording: RestChange?
    private var peek = ExercisePeek()
    /// Sin entreno en curso, las rutinas para empezarlo aquí.
    private var startable: WatchSnapshot.Start?
    /// El día del entreno empezado aquí, mientras no llegue del iPhone: lo que llega sin entreno
    /// es de antes de pedírselo y no lo termina.
    private var startedHere: LocalDate?
    /// El último ejercicio dicho al iPhone.
    private var publishedExercise: ExerciseOnWatch?

    let clock: any Clock
    private let recorder: any WorkoutRecorder
    private let restAlert: any RestAlert
    /// Pide al iPhone que termine el entreno terminado aquí. `nil` sin iPhone (la demo).
    private let phone: (any PhoneWorkoutFinisher)?
    /// Pide al iPhone que empiece el entreno empezado aquí. `nil` sin iPhone (la demo).
    private let phoneStarter: (any PhoneWorkoutStarter)?
    /// Manda al iPhone los cambios del descanso. `nil` sin iPhone (la demo).
    private let restPublisher: (any RestPublisher)?
    /// Dice al iPhone en qué ejercicio se está. `nil` sin iPhone (la demo).
    private let exercisePublisher: (any ExercisePublisher)?
    /// Manda al iPhone las reps cambiadas aquí. `nil` sin iPhone (la demo).
    let repsPublisher: (any RepsPublisher)?

    public init(
        clock: any Clock, recorder: any WorkoutRecorder, restAlert: any RestAlert,
        phone: (any PhoneWorkoutFinisher)? = nil, phoneStarter: (any PhoneWorkoutStarter)? = nil,
        restPublisher: (any RestPublisher)? = nil, exercisePublisher: (any ExercisePublisher)? = nil,
        repsPublisher: (any RepsPublisher)? = nil
    ) {
        self.clock = clock
        self.recorder = recorder
        self.restAlert = restAlert
        self.phone = phone
        self.phoneStarter = phoneStarter
        self.restPublisher = restPublisher
        self.exercisePublisher = exercisePublisher
        self.repsPublisher = repsPublisher
        recorder.onMetrics = { [weak self] in self?.metrics = Metrics($0) }
    }

    public var screen: Screen {
        switch phase {
        case .recording, .ending:
            return .workout
        case .summary(let summary):
            return .summary(summary)
        case .idle, .starting:
            if let shownWorkout {
                return .ready(Ready(routine: shownWorkout.routineName, detail: WatchText.exerciseCount(exercises.count),
                                    error: startError, isStarting: phase == .starting, tint: workoutTint))
            }
            if waiting { return .message(WatchText.waiting) }
            let routines = routineRows
            return routines.isEmpty ? .message(WatchText.noWorkout) : .routines(routines)
        }
    }

    /// Las rutinas que se pueden empezar aquí, con el color de cada una; las que no tienen
    /// ejercicios, no (no hay nada que medir). La que toca, primera; las otras, en su orden.
    private var routineRows: [RoutineRow] {
        guard let startable else { return [] }
        let rows = startable.routines.filter { !$0.plan.exercises.isEmpty }.map { routine in
            RoutineRow(id: routine.id, name: routine.plan.routineName, tint: tint(of: routine.id),
                       detail: startable.rotation.map { detail(of: routine, in: $0) }, isDue: routine.id == startable.rotation?.due)
        }
        return rows.filter(\.isDue) + rows.filter { !$0.isDue }
    }

    /// Los días, con la fecha del reloj: lo recibido puede ser de ayer.
    private func detail(of routine: WatchSnapshot.Routine, in rotation: WatchSnapshot.Rotation) -> String {
        routine.id == rotation.due
            ? WatchText.due(exercises: routine.plan.exercises.count)
            : WatchText.lastDone(rotation.lastWorkouts[routine.id], today: clock.today())
    }

    /// El de la rutina entre todas las del iPhone (también las que no salen), como en el iPhone.
    private func tint(of routine: RoutineID) -> RoutineTint? {
        RoutineTint.of(routine, in: startable?.routines.map(\.id) ?? [])
    }

    /// La pantalla de «Empezar» de la rutina elegida: su nombre y cuántos ejercicios tiene, como la
    /// del entreno empezado en el iPhone (los nombres no se leían y obligaban a desplazar hasta
    /// «Empezar»).
    public var chosen: Ready? {
        guard let routine = chosenPlan else { return nil }
        return Ready(routine: routine.plan.routineName, detail: WatchText.exerciseCount(routine.plan.exercises.count),
                     error: startError, isStarting: phase == .starting, tint: tint(of: routine.id))
    }

    private var chosenPlan: WatchSnapshot.Routine? {
        guard let chosenRoutine else { return nil }
        return startable?.routines.first { $0.id == chosenRoutine }
    }

    public var currentExercise: Exercise? {
        exercises.indices.contains(exerciseIndex) ? exercises[exerciseIndex] : nil
    }

    /// El ejercicio que se ve: el que se mira con la corona mientras se descansa o, si no, en el que
    /// se está. Se lee cada segundo, como `time`.
    public var visibleExerciseIndex: Int {
        let now = recorder.elapsed()
        guard rest.isRunning(at: now), let index = peek.index(at: now) else { return exerciseIndex }
        return clamped(index)
    }

    /// Se lee cada segundo: depende del tiempo que lleva la sesión.
    public var time: Time {
        let now = recorder.elapsed()
        let state = rest.state(at: now)
        let (resting, restPhase): (Duration, RestPhase) = switch state {
        case .idle: (.zero, .idle)
        case .resting(let elapsed): (elapsed, .resting)
        case .overdue(let elapsed): (elapsed, .overdue)
        }
        return Time(elapsed: WatchText.duration(now), rest: WatchText.duration(resting), restLabel: WatchText.restLabel(state),
                    restHint: WatchText.restHint(state), restPhase: restPhase, restProgress: state.progress)
    }

    /// Lo último del iPhone. Si se estaba midiendo y el entreno ha terminado allí, se termina aquí;
    /// salvo si se empezó aquí y aún no ha llegado allí.
    public func receive(_ snapshot: WatchSnapshot) async {
        waiting = false
        startable = snapshot.start
        if chosenRoutine != nil, chosenPlan == nil { closeChosen() }
        let today = clock.today()
        guard let workout = snapshot.workout, workout.date == today else {
            if startedHere == today, phase == .recording { return }
            let finished = finishedWorkout(completedRecords: snapshot.start?.date == today ? snapshot.start?.completedRecords : nil)
            shownWorkout = nil
            forgetReps()
            workoutTint = nil
            records = 0
            exercises = []
            exerciseIndex = 0
            if let finished { await finish(finished) }
            return
        }
        // Con un entreno en curso (empezado aquí o allí), ya no se elige rutina.
        startedHere = nil
        closeChosen()
        show(workout)
    }

    private func show(_ workout: WatchSnapshot.Workout) {
        let key = WorkoutKey(date: workout.date, routineName: workout.routineName)
        if key != shownWorkout {
            shownWorkout = key
            exerciseIndex = 0
            peek.end()
            closeExerciseList()
            forgetReps()
        }
        self.workout = workout
        confirmReps()
        workoutTint = workout.routineID.flatMap { RoutineTint.of($0, in: workout.routineOrder) }
        records = workout.records
        showExercises()
        exerciseIndex = clamped(exerciseIndex)
        publishExercise()
    }

    /// Los ejercicios del entreno, con las reps cambiadas aquí.
    func showExercises() {
        guard let workout else { return }
        let count = workout.exercises.count
        exercises = workout.exercises.map(withRepsFromHere).enumerated().map { index, exercise in
            Exercise(
                id: index,
                exerciseID: exercise.id,
                name: exercise.name,
                position: WatchText.position(index, of: count),
                weight: WatchText.weight(exercise.weight),
                planReps: WatchText.planReps(exercise),
                seriesReps: WatchText.seriesReps(exercise),
                summary: WatchText.summary(exercise),
                lastReps: exercise.lastAtTodayWeight.map { LogText.reps($0.reps) },
                isSkipped: exercise.skipped,
                status: exercise.skipped ? WatchText.skipped : nil,
                firstTime: exercise.isFirstTime ? WatchText.firstTime : nil,
                spokenPosition: WatchText.spokenPosition(index, of: count),
                spokenReps: WatchText.spokenReps(WatchText.plannedReps(exercise)),
                spokenLastReps: exercise.lastAtTodayWeight.map { WatchText.spokenReps($0.reps) },
                editableSeries: canChangeReps(of: exercise) ? WatchText.plannedReps(exercise).enumerated().map(WatchText.spokenSeries) : []
            )
        }
    }

    /// Dice al iPhone en cuál se está, si ha cambiado. `repeating`: aunque no, por si se perdió o iOS cerró
    /// la app allí.
    private func publishExercise(repeating: Bool = false) {
        guard phase == .recording, let day = shownWorkout?.date, let exercise = currentExercise?.exerciseID else { return }
        let current = ExerciseOnWatch(exercise: exercise, day: day)
        guard repeating || current != publishedExercise else { return }
        publishedExercise = current
        exercisePublisher?.publish(current)
    }

    private func clamped(_ index: Int) -> Int {
        min(max(index, 0), max(exercises.count - 1, 0))
    }

    /// Pasa al ejercicio en esa posición, sin salirse de los que hay.
    public func showExercise(at index: Int) {
        exerciseIndex = clamped(index)
        publishExercise()
    }

    /// Deslizar en vertical durante la serie: el ejercicio siguiente o el anterior. Descansando no, que ahí
    /// se mira otro con `turnCrown`.
    public func swipeExercise(horizontal: Double, vertical: Double) {
        let step = ExerciseSwipe.step(horizontal: horizontal, vertical: vertical)
        guard step != 0, !rest.isRunning(at: recorder.elapsed()) else { return }
        showExercise(at: exerciseIndex + step)
    }

    /// La lista de ejercicios se ha movido sola, con la corona o el dedo: descansando, solo mira otro, sin
    /// cambiar el que se hace. Durante la serie está bloqueada (`swipeExercise`); si aún acaba de moverse
    /// al terminar el descanso, el que queda a la vista es el que se hace.
    public func turnCrown(to index: Int) {
        let now = recorder.elapsed()
        guard rest.isRunning(at: now) else { return showExercise(at: index) }
        let index = clamped(index)
        if index == exerciseIndex {
            peek.end()
        } else {
            peek.look(at: index, now: now)
        }
    }

    /// Tocar la tarjeta del ejercicio: todos los del entreno.
    public func openExerciseList() {
        isExerciseListPresented = true
    }

    /// Tocar uno de la lista: salta a él.
    public func pickExercise(at index: Int) {
        showExercise(at: index)
        closeExerciseList()
    }

    public func closeExerciseList() {
        isExerciseListPresented = false
    }

    /// Tocar una rutina de la lista: su pantalla de «Empezar».
    public func choose(_ routine: RoutineID) {
        guard startable?.routines.contains(where: { $0.id == routine }) == true else { return }
        startError = nil
        chosenRoutine = routine
    }

    /// Volver de la pantalla de «Empezar» a la lista.
    public func closeChosen() {
        chosenRoutine = nil
        replacePrompt = nil
    }

    /// «Empezar» en la pantalla de la rutina elegida: si hoy ya hay un entreno terminado, antes
    /// pregunta (empezar otro lo sustituye), como en el iPhone.
    public func requestStartChosen() async {
        guard let routine = chosenPlan else { return }
        if let done = startable?.completedRoutineName, startable?.date == clock.today() {
            replacePrompt = ReplacePrompt(title: TodayText.replaceTitle(done), message: TodayText.replaceMessage(routine.plan.routineName))
            return
        }
        await startChosen()
    }

    /// «Sustituir». Recibe el aviso como en el iPhone: SwiftUI cierra la alerta antes de la acción.
    public func confirmReplace(_ prompt: ReplacePrompt) async {
        replacePrompt = nil
        await startChosen()
    }

    public func cancelReplace() {
        replacePrompt = nil
    }

    /// Mide en seguida, con lo que el iPhone creará, y le pide que empiece el entreno. Si mientras
    /// arrancaba ha llegado un entreno del iPhone, se queda ese: manda el iPhone.
    private func startChosen() async {
        guard let routine = chosenPlan else { return }
        let today = clock.today()
        guard await beginRecording(), shownWorkout == nil else { return }
        closeChosen()
        startedHere = today
        show(WatchSnapshot.Workout(date: today, routineName: routine.plan.routineName, exercises: routine.plan.exercises,
                                   routineID: routine.id, routineOrder: startable?.routines.map(\.id) ?? []))
        phoneStarter?.requestStart(PhoneWorkoutStart(routine: routine.id, day: today))
    }

    /// «Empezar» con el entreno ya en curso en el iPhone, o el iPhone que abre la app para el
    /// entreno.
    public func start() async {
        await beginRecording()
    }

    /// Empieza a medir; devuelve si ha podido.
    @discardableResult
    private func beginRecording() async -> Bool {
        switch phase {
        case .idle, .summary: break
        case .starting, .recording, .ending: return false
        }
        phase = .starting
        startError = nil
        // Antes de empezar: la primera medida puede llegar mientras arranca.
        metrics = Metrics(WorkoutMetrics())
        do {
            try await recorder.start(on: clock.today())
        } catch {
            phase = .idle
            startError = WatchText.startFailed
            return false
        }
        rest = SharedRest()
        peek.end()
        tab = .workout
        phase = .recording
        publishExercise(repeating: true)
        if let change = restBeforeRecording {
            restBeforeRecording = nil
            receiveRest(change)
        }
        return true
    }

    /// Un toque en el tiempo o el doble toque: a cero, empieza el descanso; contando, lo para.
    public func tapRest() {
        guard phase == .recording else { return }
        let change = rest.tap(at: recorder.elapsed(), moment: clock.now())
        restPublisher?.publish(updateRest() ? change.alertedByWatch() : change)
        publishExercise(repeating: true)
    }

    /// Un cambio del descanso hecho en el iPhone. Midiendo, de vibrar se encarga el reloj, y se lo dice;
    /// lo demás no se contesta.
    public func receiveRest(_ change: RestChange) {
        guard phase == .recording else {
            restBeforeRecording = change
            return
        }
        guard rest.apply(change, at: recorder.elapsed(), moment: clock.now()) else { return }
        if updateRest() { restPublisher?.publish(change.alertedByWatch()) }
    }

    /// Tras un cambio del descanso: se deja de mirar otro ejercicio y se programa la vibración, o se quita.
    /// Devuelve si el reloj va a vibrar.
    private func updateRest() -> Bool {
        peek.end()
        guard let delay = rest.timeToAlert(at: recorder.elapsed()) else {
            restAlert.cancel()
            return false
        }
        restAlert.schedule(after: delay)
        return true
    }

    /// «Terminar» en el reloj: pregunta antes (decisión del usuario, 2026-10-31).
    public func requestFinish() {
        guard phase == .recording else { return }
        isFinishPromptPresented = true
    }

    /// «Terminar» en la pregunta: termina aquí y pide al iPhone que lo termine allí, sin preguntar
    /// (decisión del usuario, 2026-10-31). El descanso acaba en los dos, aunque en el iPhone falte algo y
    /// el entreno siga abierto.
    public func confirmFinish() async {
        isFinishPromptPresented = false
        guard phase == .recording else { return }
        if rest.isRunning(at: recorder.elapsed()) { restPublisher?.publish(rest.stop(moment: clock.now())) }
        if let day = shownWorkout?.date { phone?.requestFinish(on: day) }
        await finish()
    }

    public func cancelFinish() {
        isFinishPromptPresented = false
    }

    /// Lo confirmado en el reloj, o el entreno terminado en el iPhone (sin preguntar): deja de
    /// medir, lo guarda en Salud y enseña el resumen.
    public func finish() async {
        await finish(finishedWorkout())
    }

    /// El entreno que se ve, para el resumen. `completedRecords`, los del iPhone al terminarlo allí.
    private func finishedWorkout(completedRecords: Int? = nil) -> FinishedWorkout? {
        shownWorkout.map { FinishedWorkout(routineName: $0.routineName, tint: workoutTint, records: completedRecords ?? records) }
    }

    private func finish(_ workout: FinishedWorkout?) async {
        isFinishPromptPresented = false
        guard phase == .recording else { return }
        phase = .ending
        startedHere = nil
        restAlert.cancel()
        rest = SharedRest()
        peek.end()
        closeExerciseList()
        cancelReps()
        if let summary = try? await recorder.end() {
            phase = .summary(Summary(summary, of: workout))
        } else {
            phase = .idle
        }
    }

    /// Tocar el resumen.
    public func dismissSummary() {
        guard case .summary = phase else { return }
        phase = .idle
        tab = .workout
    }
}
