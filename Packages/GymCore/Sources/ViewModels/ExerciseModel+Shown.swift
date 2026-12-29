import Domain
import Presentation

/// La sesión que se mira en la ficha de un ejercicio, igual en las tres pestañas (decisión del usuario,
/// 2026-12-29): su peso, cómo fue y sus reps serie a serie, con las barras de las últimas sesiones o la gráfica
/// debajo; tocar una barra o un punto la cambia. Se entra desde «+1 rep» en Entrenar, así que empieza en la
/// sesión de la que sale el plan (2026-12-28); desde el Historial, en la que se estaba viendo (2026-12-29).
extension ExerciseModel {
    public struct ShownSession: Hashable, Sendable {
        public let date: LocalDate
        /// "32 kg"; `nil`, sin peso.
        public let weight: String?
        /// "Te falta 1 rep" o, de otra sesión, "Faltaron 7 reps"; con el e1RM y las reps totales, su valor,
        /// que no se ve en ningún otro sitio.
        public let title: String
        /// `nil` si el título es un valor.
        public let meetsTarget: Bool?
        public let series: [SeriesResult]
        /// Lo que se ve sin leerlo (la fecha resaltada y el objetivo, que lo dice el color), para VoiceOver:
        /// "10 oct, objetivo 10".
        public let spokenDetail: String
        /// Entera, para VoiceOver en la gráfica.
        public let spoken: String
    }

    public struct SeriesResult: Hashable, Sendable {
        public let reps: String
        /// `nil`, sin apuntar.
        public let meetsTarget: Bool?
        /// Para VoiceOver: "Serie 1, 9, cumple".
        public let spoken: String
    }

    /// Las barras de «Últimas».
    public struct Strip: Hashable, Sendable {
        public let bars: [StripBar]
        /// La de la sesión que se mira.
        public let selectedBar: Int?
    }

    /// `nil` si nunca se ha hecho.
    public var shown: ShownSession? {
        guard let date = shownDate, let done = data.history.session(on: date)?.log(of: exercise) else { return nil }
        let isPlan = date == planDate
        // La del plan, con el objetivo al día.
        let log = isPlan ? data.history.planLog(for: exercise, today: planningDay) ?? done : done
        let value = chart.flatMap { chart in
            chart.points.first { $0.date == date }.flatMap { ExerciseText.result(chart.measure, value: $0.value) }
        }
        let missing = log.repsToTarget
        return ShownSession(
            date: date,
            weight: log.weight > 0 ? LogText.weight(log.weight) : nil,
            title: value ?? (isPlan ? ExerciseText.plan(repsToTarget: missing) : ExerciseText.past(repsToTarget: missing)),
            meetsTarget: value == nil ? log.repShortfall == 0 : nil,
            series: results(log),
            spokenDetail: ExerciseText.spokenDetail(day: dayText(date), target: log.targetReps),
            spoken: ExerciseText.spokenSession(done, day: dayText(date), record: nil)
        )
    }

    /// `nil` si «Últimas» no es lo que se ve.
    public var strip: Strip? {
        guard tab == .recent else { return nil }
        let sessions = recentSessions
        let bars = HistoryStrip.bars(of: sessions)
        return Strip(bars: bars, selectedBar: sessions.firstIndex { $0.date == shownDate }.map { bars.count - sessions.count + $0 })
    }

    /// El dedo en una barra; en un hueco (`nil`) no cambia nada.
    public func selectBar(_ index: Int?) {
        guard let index, let strip else { return }
        let sessions = recentSessions
        let position = index - (strip.bars.count - sessions.count)
        guard sessions.indices.contains(position) else { return }
        chosenSession = sessions[position].date
    }

    /// El dedo en la gráfica, en la fecha de `day`: la sesión más cercana; fuera (`nil`) no cambia nada.
    public func selectPoint(near day: LocalDate?) {
        guard let date = day.flatMap({ chart?.date(nearestTo: $0) }) else { return }
        chosenSession = date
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

    /// La elegida o, si la pestaña no la tiene, la del plan; si tampoco, la última que tenga.
    private var shownDate: LocalDate? {
        let dates = tab == .recent ? recentSessions.map(\.date) : chart?.points.map(\.date) ?? []
        return [chosenSession, planDate].compactMap(\.self).first(where: dates.contains) ?? dates.last
    }

    private var planDate: LocalDate? { data.history.planSession(for: exercise, today: planningDay)?.date }

    /// El día para el que se mira el plan: hoy o, si el entreno de hoy ya está hecho, mañana, para que
    /// cuente.
    private var planningDay: LocalDate {
        let today = clock.today()
        return data.history.session(on: today)?.completed == true ? today.adding(days: 1) : today
    }

    private func results(_ log: ExerciseLog) -> [SeriesResult] {
        log.seriesReps.enumerated().map { index, reps in
            SeriesResult(reps: LogText.reps([reps]),
                         meetsTarget: reps.map { RepOutcome(reps: $0, target: log.targetReps).meetsTarget },
                         spoken: [CardAccessibilityText.seriesLabel(index), LogText.spokenReps(reps), ExerciseText.seriesResult(reps, target: log.targetReps)]
                             .filter { !$0.isEmpty }.joined(separator: ", "))
        }
    }
}
