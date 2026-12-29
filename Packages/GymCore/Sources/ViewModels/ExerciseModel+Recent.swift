import Domain
import Presentation

/// «Últimas» en la ficha de un ejercicio (decisión del usuario, 2026-12-28): lo que falta para el objetivo
/// y en qué series. Se entra desde «+1 rep» en Entrenar, así que empieza en la sesión de la que sale el plan,
/// serie a serie, con las barras de las últimas debajo; tocar una enseña la suya. Desde el Historial empieza en
/// la sesión que se estaba viendo (decisión del usuario, 2026-12-29).
extension ExerciseModel {
    public struct Recent: Hashable, Sendable {
        /// "Te falta 1 rep"; de otra sesión, "Faltaron 7 reps".
        public let title: String
        public let isBelowTarget: Bool
        /// "32 kg · objetivo 9".
        public let load: String
        /// De qué día es, para VoiceOver: a la vista ya lo dice la fecha resaltada debajo de las barras.
        public let day: String
        public let series: [SeriesResult]
        public let bars: [StripBar]
        /// La barra que se está mirando.
        public let selectedBar: Int?
    }

    public struct SeriesResult: Hashable, Sendable {
        public let reps: String
        /// "cumple" o "falta 1".
        public let result: String
        /// `nil`, sin apuntar.
        public let meetsTarget: Bool?
        /// Para VoiceOver: "Serie 1, 9, cumple".
        public let spoken: String
    }

    /// Las seis últimas con reps, la más antigua primero, aunque sean de hace meses. Si se abre desde una
    /// anterior, las seis que acaban en ella.
    var recentSessions: [ExerciseSession] {
        let done = data.history.filter { $0.log(of: exercise)?.isDone == true }
        let latest = lastSessions(of: done)
        guard let openedDay, !latest.contains(where: { $0.date == openedDay }), done.session(on: openedDay) != nil else { return latest }
        return lastSessions(of: done.filter { $0.date <= openedDay })
    }

    private func lastSessions(of history: [Session]) -> [ExerciseSession] {
        history.lastSessions(for: exercise, limit: RecentWindow.maxSessions).reversed()
    }

    /// `nil` si «Últimas» no es lo que se ve.
    public var recent: Recent? {
        let sessions = recentSessions
        guard tab == .recent, let latest = sessions.last else { return nil }
        let plan = data.history.planSession(for: exercise, today: planningDay)
        let shown = sessions.first { $0.date == chosenSession } ?? sessions.first { $0.date == plan?.date } ?? latest
        let day = dayText(shown.date)
        let bars = HistoryStrip.bars(of: sessions)
        let selectedBar = sessions.firstIndex { $0.date == shown.date }.map { bars.count - sessions.count + $0 }

        guard shown.date == plan?.date, let log = data.history.planLog(for: exercise, today: planningDay) else {
            let missing = shown.log.repsToTarget
            return Recent(title: ExerciseText.past(repsToTarget: missing), isBelowTarget: missing.map { $0 > 0 } ?? false,
                          load: ExerciseText.load(shown.log), day: day,
                          series: results(shown.log), bars: bars, selectedBar: selectedBar)
        }
        return Recent(title: ExerciseText.plan(repsToTarget: log.repsToTarget), isBelowTarget: log.repShortfall > 0,
                      load: ExerciseText.load(log), day: day,
                      series: results(log), bars: bars, selectedBar: selectedBar)
    }

    /// Un toque en una barra; en un hueco (`nil`) no cambia nada.
    public func selectBar(_ index: Int?) {
        let sessions = recentSessions
        guard let index, let recent else { return }
        let position = index - (recent.bars.count - sessions.count)
        guard sessions.indices.contains(position) else { return }
        chosenSession = sessions[position].date
    }

    /// El día para el que se mira el plan: hoy o, si el entreno de hoy ya está hecho, mañana, para que
    /// cuente.
    private var planningDay: LocalDate {
        let today = clock.today()
        return data.history.session(on: today)?.completed == true ? today.adding(days: 1) : today
    }

    private func results(_ log: ExerciseLog) -> [SeriesResult] {
        log.seriesReps.enumerated().map { index, reps in
            let result = ExerciseText.seriesResult(reps, target: log.targetReps)
            return SeriesResult(reps: LogText.reps([reps]), result: result,
                                meetsTarget: reps.map { RepOutcome(reps: $0, target: log.targetReps).meetsTarget },
                                spoken: [CardAccessibilityText.seriesLabel(index), LogText.spokenReps(reps), result]
                                    .filter { !$0.isEmpty }.joined(separator: ", "))
        }
    }
}
