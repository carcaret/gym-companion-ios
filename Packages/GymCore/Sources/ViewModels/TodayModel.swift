import Application
import Domain
import Observation
import Presentation

/// La pestaña Entrenar (`views/hoy.js` de la PWA): ver lo que toca, entrenar y terminar. Todo
/// lo que pinta la vista sale de aquí ya calculado; las reglas son del dominio
/// (`TrainingData+Workout`) y los textos, de `TodayText`. Va en cuatro ficheros: los tipos, este (el
/// día que se ve y empezar), el entreno en curso (`+Workout`) y el selector de ejercicios
/// (`+Picker`). El estado es `internal` para que lo vean las extensiones de los otros ficheros.
@MainActor
@Observable
public final class TodayModel {
    // MARK: - Estado

    var storedStage: Stage = .selector
    /// Se ha vuelto a Entrenar con el entreno en curso. Al abrir la app, no: sale el entreno.
    var hasLeftWorkout = false
    /// La tarjeta abierta del entreno (como mucho una), por ejercicio: sigue abierta aunque cambie
    /// de posición.
    var openExercise: ExerciseID? {
        didSet { isWatchFollowed = openExercise == nil }
    }
    /// El ejercicio en el que se está en el reloj, lo último que ha dicho.
    var exerciseOnWatch: ExerciseOnWatch?
    /// Si lo último elegido es del reloj (o aquí están todos cerrados).
    var isWatchFollowed = true
    var editing = LogEditing()
    var pickerPurpose: PickerPurpose?
    public var pickerQuery = ""
    /// Solo hoy o siempre, en el selector abierto.
    public var pickerScope = ExerciseScope.today
    public var isCreatePresented = false
    public var createName = ""
    /// El grupo del ejercicio nuevo, en su pantalla (como en el editor del catálogo).
    public var createGroup: MuscleGroup?
    /// El mensaje de la pantalla de crear: por qué se ha vuelto a abrir (`TodayText.alreadyExists`).
    public internal(set) var createMessage: String?
    public internal(set) var replacePrompt: ReplacePrompt?
    public internal(set) var removalPrompt: RemovalPrompt?
    /// El globo de «Finalizar entreno».
    public internal(set) var isFinishPromptPresented = false
    public internal(set) var reciprocalOffer: ReciprocalOffer?
    /// Cuándo empezó el entreno, en el tiempo de `uptime` (`elapsed`).
    var workoutStart: Duration?
    /// Un tiempo que solo avanza, como el del descanso (`RestModel`).
    var uptime: @MainActor () -> Duration = {
        let start = ContinuousClock.now
        return { start.duration(to: .now) }
    }()

    /// El último día en que se ha mirado la pantalla (`refreshDay`).
    private var shownDate: LocalDate

    let app: AppModel
    private let clock: any Clock
    /// Abre el reloj al empezar el entreno, para que lo mida. `nil` sin reloj (la demo).
    private let watchLauncher: (any WatchWorkoutLauncher)?

    public init(app: AppModel, clock: any Clock, watchLauncher: (any WatchWorkoutLauncher)? = nil) {
        self.app = app
        self.clock = clock
        self.watchLauncher = watchLauncher
        shownDate = clock.today()
    }

    var data: TrainingData { app.current }
    /// Siempre el del reloj, que no avisa al cambiar de día: leer `shownDate` hace que la pantalla se
    /// repinte cuando lo cambia `refreshDay`.
    var today: LocalDate {
        _ = shownDate
        return clock.today()
    }
    var todaySession: Session? { data.history.session(on: today) }
    var activeSession: Session? { data.activeWorkout(on: today) }

    /// Lo tecleado en un campo del entreno que aún no se ha aplicado (`TypedValue`).
    public var typed: TypedValue? { editing.typed }

    /// Con un entreno en curso, siempre el entreno.
    public var stage: Stage { activeSession != nil ? .active : storedStage }

    /// El de la barra: «Entrenar» y, con un entreno en curso, el nombre de su rutina.
    public var title: String {
        activeSession.map { data.routines.name(of: $0.routineID) } ?? TodayText.tab
    }

    // MARK: - El día que se ve

    /// El elegido o, si no se ha elegido ninguno, el que toca (`dueRoutine`).
    private var shownRoutine: RoutineID? {
        if case .day(let routine) = storedStage, data.routines.routine(routine) != nil { return routine }
        return data.dueRoutine(on: today)
    }

    /// Los días entre los que se elige, en su orden.
    public var dayOptions: [DayOption] {
        let shown = shownRoutine
        return data.routines.map { DayOption(id: $0.id, name: RoutineText.shortName($0.name), isSelected: $0.id == shown) }
    }

    /// El día que se ve: el que toca o el elegido. Sin los datos cargados, `nil`: con las rutinas aún
    /// vacías enseñaría un momento otro día y la explicación de la primera vez.
    public var day: Day? {
        guard app.data != nil, let id = shownRoutine, let routine = data.routines.routine(id) else { return nil }
        let planned = data.plannedExercises(of: id, on: today)
        let logs = planned.map(plannedLog)
        return Day(id: id, name: RoutineText.shortName(routine.name), tint: RoutineTint.of(id, in: data.routines.map(\.id)),
                   overline: id == data.dueRoutine(on: today) ? TodayText.dueToday : data.history.lastWorkout(of: id).map { TodayText.lastDone($0.date) },
                   contents: TodayText.contents(exercises: logs.count, series: logs.reduce(0) { $0 + $1.series }),
                   pendingNote: planned == routine.exerciseIDs || activeSession?.routineID == id ? nil : pendingNote(of: id),
                   exercises: logs.map(plannedExercise))
    }

    /// Lo que toca de un ejercicio: lo de la sesión de la que sale el plan o, si nunca se hizo, los
    /// valores por defecto, sin reps.
    private func plannedLog(_ exercise: ExerciseID) -> ExerciseLog {
        let seed = data.history.bestRecentSeed(for: exercise, today: today)
        return ExerciseLog(exerciseID: exercise, series: seed.series, targetReps: seed.targetReps, actualReps: seed.actualReps, weight: seed.weight)
    }

    private func plannedExercise(_ log: ExerciseLog) -> PlannedExercise {
        let name = data.catalog.name(of: log.exerciseID)
        let missing = data.history.repsToTarget(for: log.exerciseID, today: today)
        return PlannedExercise(exerciseID: log.exerciseID, name: name, group: data.catalog[log.exerciseID]?.group,
                               weight: log.weight > 0 ? LogText.weight(log.weight) : nil, reps: LogText.reps(log.seriesReps),
                               tag: missing.map { TargetTag(text: TodayText.targetTag(repsToTarget: $0), isBelowTarget: $0 > 0) },
                               spoken: TodayText.spokenExercise(name, log: log, repsToTarget: missing))
    }

    private func pendingNote(of routine: RoutineID) -> String? {
        data.pendingSwaps[routine].map {
            TodayText.pendingSwapNote(to: data.catalog.name(of: $0.to), from: data.catalog.name(of: $0.from))
        }
    }

    /// Mirar otro día.
    public func select(_ routine: RoutineID) {
        storedStage = .day(routine)
    }

    /// Tocar otra vez la pestaña: el día que toca. Con un entreno en curso se sale de él sin terminarlo
    /// (`leaveWorkout`), y se sigue desde ahí. Cambiar de pestaña no lo hace: en iOS cada pestaña
    /// conserva su pantalla.
    public func reselect() {
        storedStage = .selector
        if activeSession == nil { openExercise = nil }
        leaveWorkout()
    }

    /// Al volver a la app, que puede ser otro día: se vuelve al que toca. El mismo día no cambia nada.
    public func refreshDay() {
        guard shownDate != clock.today() else { return }
        shownDate = clock.today()
        storedStage = .selector
        replacePrompt = nil
    }

    // MARK: - Empezar

    /// El botón de la cabecera: «Seguir con el entreno», que lleva al que está en curso aunque se mire
    /// otro día, o «Empezar» el que se ve, que antes pregunta si hoy ya hay uno terminado.
    public func requestStart() async {
        guard activeSession == nil else { return resumeWorkout() }
        guard let routine = shownRoutine else { return }
        if let done = todaySession, done.completed {
            replacePrompt = ReplacePrompt(title: TodayText.replaceTitle(data.routines.name(of: done.routineID)),
                                          message: TodayText.replaceMessage(data.routines.name(of: routine)))
            return
        }
        await start()
    }

    /// «Sustituir». No lee `replacePrompt`: SwiftUI cierra el diálogo (`cancelReplace`) antes de
    /// ejecutar la acción del botón. Recibe el aviso como los demás `confirm…`, aunque no lo use.
    public func confirmReplace(_ prompt: ReplacePrompt) async {
        replacePrompt = nil
        await start()
    }

    public func cancelReplace() {
        replacePrompt = nil
    }

    /// Empieza sin preguntar: el entreno de hoy, si lo hay, se sustituye. Abre el reloj para que
    /// mida el entreno. Debajo del entreno queda Entrenar en el día que toca: termine donde
    /// termine, se vuelve ahí.
    public func start() async {
        guard activeSession == nil, let routine = shownRoutine else { return }
        await begin(routine)
        await watchLauncher?.launch()
    }

    /// El entreno empezado en el reloj, que ya mide y ya preguntó allí si había que sustituir el de
    /// hoy: se empieza como con «Empezar», y también se abre el entreno aquí, sin abrir el reloj (decisión del
    /// usuario, 2026-12-27). Lo de otro día (llegado tarde), de una rutina que ya no existe o con un entreno
    /// ya en curso no hace nada: manda el del iPhone, que el reloj recibe y enseña.
    public func startFromWatch(_ request: PhoneWorkoutStart) async {
        guard request.day == today, activeSession == nil, data.routines.routine(request.routine) != nil else { return }
        replacePrompt = nil
        await begin(request.routine)
    }

    private func begin(_ routine: RoutineID) async {
        var data = data
        data.startWorkout(routine: routine, on: today)
        storedStage = .selector
        hasLeftWorkout = false
        workoutStart = uptime()
        openExercise = nil
        editing.reset()
        await app.update(data)
    }

    // MARK: - Ayudas

    func card(for log: ExerciseLog, index: Int, isOpen: Bool, editable: Bool, anchor: LocalDate) -> ExerciseCard {
        ExerciseCard(
            log: log, data: data, isOpen: isOpen, isEditable: editable, anchor: anchor,
            focusedSeries: editable ? editing.focusedSeries(at: index) : nil,
            errors: editable ? editing.validationErrors[index] ?? [] : [], showsRecords: editable
        )
    }
}
