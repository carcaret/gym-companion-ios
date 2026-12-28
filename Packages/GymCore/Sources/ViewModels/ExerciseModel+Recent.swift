import Domain
import Presentation

/// «Últimas» en la ficha de un ejercicio (decisión del usuario, 2026-12-28): lo que falta para el objetivo
/// y por qué. Se entra desde «+1 rep» en Entrenar, así que empieza en la sesión de la que sale el plan,
/// serie a serie, con las barras de las últimas debajo; tocar una enseña la suya.
extension ExerciseModel {
    public struct Recent: Hashable, Sendable {
        /// "Te falta 1 rep"; de otra sesión, "Faltaron 7 reps".
        public let title: String
        public let isBelowTarget: Bool
        /// "32 kg · objetivo 9".
        public let load: String
        /// De qué sesión es.
        public let origin: String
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

    /// Las seis últimas con reps, la más antigua primero, aunque sean de hace meses.
    var recentSessions: [ExerciseSession] {
        data.history.filter { $0.log(of: exercise)?.isDone == true }.lastSessions(for: exercise, limit: RecentWindow.maxSessions).reversed()
    }

    /// `nil` si «Últimas» no es lo que se ve.
    public var recent: Recent? {
        let sessions = recentSessions
        guard tab == .recent, let latest = sessions.last else { return nil }
        let plan = data.history.planSession(for: exercise, today: planningDay)
        let shown = sessions.first { $0.date == chosenSession } ?? sessions.first { $0.date == plan?.date } ?? latest
        let isLatest = shown.date == latest.date
        let day = dayText(shown.date)
        let bars = HistoryStrip.bars(of: sessions)
        let selectedBar = sessions.firstIndex { $0.date == shown.date }.map { bars.count - sessions.count + $0 }

        guard shown.date == plan?.date, let log = data.history.planLog(for: exercise, today: planningDay) else {
            let missing = shown.log.repsToTarget
            return Recent(title: ExerciseText.past(repsToTarget: missing), isBelowTarget: missing.map { $0 > 0 } ?? false,
                          load: ExerciseText.load(shown.log), origin: ExerciseText.otherSession(day: day, isLatest: isLatest),
                          series: results(shown.log), bars: bars, selectedBar: selectedBar)
        }
        let raisedTarget = log.targetReps > shown.log.targetReps ? log.targetReps : nil
        return Recent(title: ExerciseText.plan(repsToTarget: log.repsToTarget), isBelowTarget: log.repShortfall > 0,
                      load: ExerciseText.load(log), origin: ExerciseText.planOrigin(day: day, isLatest: isLatest, raisedTarget: raisedTarget),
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
                                spoken: [CardAccessibilityText.seriesLabel(index), reps.map(String.init) ?? "sin completar", result]
                                    .filter { !$0.isEmpty }.joined(separator: ", "))
        }
    }
}
