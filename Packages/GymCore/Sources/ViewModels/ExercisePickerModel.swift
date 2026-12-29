import Application
import Domain
import Observation
import Presentation

/// El selector de ejercicios del entreno en curso: añadir, cambiar por otro y crear uno nuevo. Lo elegido lo
/// mete en el entreno `TodayModel` (`place`).
@MainActor
@Observable
public final class ExercisePickerModel {
    public enum Purpose: Hashable, Sendable {
        case add
        case swap(index: Int)
    }

    /// El selector de ejercicios (añadir o cambiar).
    public struct Content: Hashable, Sendable {
        public let purpose: Purpose
        public let title: String
        /// Al cambiar, el ejercicio que se sustituye.
        public let subtitle: String?
        /// Ya ordenadas y filtradas por la búsqueda, sin secciones vacías.
        public let sections: [Section]
        /// Todos los de las secciones, en orden.
        public var exercises: [Exercise] { sections.flatMap { $0.rows.map(\.exercise) } }
        /// "Solo hoy" o "Siempre". No al cambiar uno puntual, que no está en la rutina.
        public let offersScope: Bool
        /// "Dejar Press Banca para siempre", con uno ya cambiado por hoy y "Siempre" elegido.
        public let keptSwap: KeptSwap?
        /// "Crear «Press Arnold»": lo buscado, si no existe, se crea de un toque, sin alerta (con el
        /// teclado abierto, la alerta se perdía al cerrarse la búsqueda; 2026-10-27).
        public let searchCreateLabel: String?
        /// "Crear nuevo ejercicio", que abre su pantalla: solo sin nada buscado.
        public let offersNewExercise: Bool
    }

    /// Dejar para siempre el ejercicio que ya se cambió solo por hoy.
    public struct KeptSwap: Hashable, Sendable {
        public let exercise: ExerciseID
        public let label: String
    }

    /// Una sección del selector; sin título cuando es la única.
    public struct Section: Hashable, Sendable {
        public let title: String?
        public let rows: [Row]
    }

    public struct Row: Hashable, Sendable, Identifiable {
        public let exercise: Exercise
        /// Segunda línea: grupo (si no lo dice la sección) y rutinas donde está.
        public let detail: String?

        public var id: ExerciseID { exercise.id }
    }

    // MARK: - Estado

    private var purpose: Purpose?
    public var query = ""
    /// Solo hoy o siempre.
    public var scope = ExerciseScope.today
    public var isCreatePresented = false
    public var createName = ""
    /// El grupo del ejercicio nuevo, en su pantalla (como en el editor del catálogo).
    public var createGroup: MuscleGroup?
    /// El mensaje de la pantalla de crear: por qué se ha vuelto a abrir (`TodayText.alreadyExists`).
    public private(set) var createMessage: String?

    /// Aplica lo tecleado en el entreno, antes de cambiarlo.
    @ObservationIgnored var commitTyping: @MainActor () async -> Void = {}
    /// Mete el ejercicio en el entreno: añadido o en el puesto del que se cambia.
    @ObservationIgnored var place: @MainActor (ExerciseID, Purpose, TrainingData) async -> Void = { _, _, _ in }

    private let app: AppModel
    private let clock: any Clock

    init(app: AppModel, clock: any Clock) {
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }
    private var today: LocalDate { clock.today() }
    private var activeSession: Session? { data.activeWorkout(on: today) }

    // MARK: - Elegir

    /// Lo que enseña; `nil`, cerrado.
    public var content: Content? {
        guard let purpose, let session = activeSession else { return nil }
        switch purpose {
        case .add: return addContent(session)
        case .swap(let index): return swapContent(session, at: index)
        }
    }

    private func addContent(_ session: Session) -> Content {
        makeContent(.add, title: TodayText.addTitle(data.routines.name(of: session.routineID)),
                    sections: [section(nil, data.addCandidates(on: today), showsGroup: true, in: session)])
    }

    private func swapContent(_ session: Session, at index: Int) -> Content? {
        guard let candidates = data.swapCandidates(at: index, scope: scope, on: today) else { return nil }
        let replaced = session.logs[index]
        // Sin grupo propio no hay "mismo grupo": una sola sección, sin título.
        let sections = candidates.group.map { group in
            [section(GroupText.name(group), candidates.sameGroup, showsGroup: false, in: session),
             section(TodayText.otherGroupsSection, candidates.others, showsGroup: true, in: session)]
        } ?? [section(nil, candidates.others, showsGroup: true, in: session)]
        let name = data.catalog.name(of: replaced.exerciseID)
        let canKeep = scope == .always && typed.isEmpty && data.canKeepSwap(at: index, on: today)
        return makeContent(.swap(index: index), title: TodayText.swapTitle, subtitle: TodayText.swapSubtitle(name),
                           sections: sections, offersScope: !replaced.oneOff,
                           keptSwap: canKeep ? KeptSwap(exercise: replaced.exerciseID, label: TodayText.keepSwap(name)) : nil)
    }

    /// Lo común a añadir y cambiar: también se puede crear uno nuevo, con lo buscado o en su pantalla.
    private func makeContent(_ purpose: Purpose, title: String, subtitle: String? = nil, sections: [Section?],
                             offersScope: Bool = true, keptSwap: KeptSwap? = nil) -> Content {
        let typed = typed
        let isNew = !typed.isEmpty && !data.catalog.hasExercise(named: typed)
        return Content(purpose: purpose, title: title, subtitle: subtitle, sections: sections.compactMap(\.self),
                       offersScope: offersScope, keptSwap: keptSwap,
                       searchCreateLabel: isNew ? TodayText.createNamed(typed) : nil, offersNewExercise: typed.isEmpty)
    }

    private var typed: String { query.trimmingWhitespace() }

    /// Los de `exercises` que casan con lo buscado; `nil` si no queda ninguno.
    private func section(_ title: String?, _ exercises: [Exercise], showsGroup: Bool, in session: Session) -> Section? {
        let rows = exercises.filter { $0.name.matches(search: query) }.map { exercise in
            let routines = data.routines.others(than: session.routineID, containing: exercise.id).map(\.name)
            return Row(exercise: exercise, detail: TodayText.pickerDetail(group: showsGroup ? GroupText.name(exercise.group) : nil,
                                                                          routines: routines))
        }
        return rows.isEmpty ? nil : Section(title: title, rows: rows)
    }

    /// "+ Ejercicio".
    public func openToAdd() {
        guard activeSession != nil else { return }
        open(.add, scope: .always)
    }

    /// Hay algún ejercicio del catálogo fuera del entreno: si no, «Cambiar por otro» no se ofrece.
    public var canSwap: Bool { data.hasSwapCandidates(on: today) }

    /// "Cambiar por otro".
    public func openToSwap(at index: Int) {
        guard canSwap, let session = activeSession, session.logs.indices.contains(index) else { return }
        open(.swap(index: index), scope: .today)
    }

    /// Con lo habitual elegido: lo que se añade se queda en la rutina y lo que se cambia, no.
    private func open(_ purpose: Purpose, scope: ExerciseScope) {
        self.purpose = purpose
        query = ""
        self.scope = scope
    }

    public func close() {
        purpose = nil
    }

    public func choose(_ exercise: ExerciseID) async {
        await commitTyping()
        guard let purpose else { return }
        self.purpose = nil
        await place(exercise, purpose, data)
    }

    // MARK: - Crear

    /// El nombre escrito en la pantalla de crear deja crear (la ✓ encendida).
    public var canCreateExercise: Bool { !createName.trimmingWhitespace().isEmpty }

    /// "Crear nuevo ejercicio" desde el selector, sin nada buscado: su pantalla, vacía y sin mensaje
    /// de error (repaso de la HIG, 2026-10-28; antes, una alerta con un campo).
    public func openCreate() {
        createName = ""
        createGroup = nil
        createMessage = nil
        isCreatePresented = true
    }

    /// "Crear «Press Arnold»": lo buscado, de un toque.
    public func createFromSearch() async {
        guard content?.searchCreateLabel != nil else { return }
        createName = typed
        createGroup = nil
        await createExercise()
    }

    /// "Crear": entra como uno elegido, añadido o cambiado, solo hoy o siempre. Si ya existe, la
    /// pantalla sigue abierta con el nombre y lo dice.
    public func createExercise() async {
        let name = createName.trimmingWhitespace()
        guard !name.isEmpty else {
            isCreatePresented = false
            return
        }
        guard let purpose else { return }
        var data = data
        guard let id = data.createExercise(named: name, group: createGroup) else {
            createMessage = TodayText.alreadyExists
            isCreatePresented = true
            return
        }
        createMessage = nil
        isCreatePresented = false
        self.purpose = nil
        createName = ""
        createGroup = nil
        await place(id, purpose, data)
    }
}
