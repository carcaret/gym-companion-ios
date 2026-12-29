/// Series de un ejercicio dentro de un grupo.
public struct ExerciseSets: Hashable, Sendable {
    public let exerciseID: ExerciseID
    public let name: String
    public let sets: Int
    public let sessions: Int
    public let setsPerWeek: Double
}

/// Trabajo indirecto que un ejercicio aporta a un grupo (en series, a `indirectFraction` cada una).
public struct IndirectSets: Hashable, Sendable {
    public let exerciseID: ExerciseID
    public let name: String
    public let sets: Double

    public init(exerciseID: ExerciseID, name: String, sets: Double) {
        self.exerciseID = exerciseID
        self.name = name
        self.sets = sets
    }
}

/// Las series de un grupo en una semana de la ventana, directas e indirectas.
public struct WeekSets: Hashable, Sendable {
    /// Su primer día.
    public let start: LocalDate
    public let sets: Double

    public init(start: LocalDate, sets: Double) {
        self.start = start
        self.sets = sets
    }
}

/// Series de un grupo muscular en una ventana de semanas (la sección Grupos musculares de Progreso).
///
/// Se cuentan series y no volumen en kg·rep: el volumen premia lo que se carga pesado y hace
/// incomparables los grupos entre sí. Aviso conocido: brazos y core salen infracontados.
public struct GroupSets: Hashable, Sendable {
    /// `nil` = ejercicios sin grupo.
    public let group: MuscleGroup?
    /// Series directas.
    public let sets: Int
    public let indirectSets: Double
    public var totalSets: Double { Double(sets) + indirectSets }
    /// Sesiones con trabajo directo.
    public let sessions: Int
    public let setsPerWeek: Double
    /// De más a menos series.
    public let exercises: [ExerciseSets]
    /// De más a menos series.
    public let indirect: [IndirectSets]

    /// Series por semana, directas e indirectas: lo que se compara con la franja. `weeks`, lo que ocupan
    /// las sesiones contadas: un mes no son semanas enteras.
    public func totalPerWeek(weeks: Double) -> Double { totalSets / weeks }

    /// Franja de referencia, en series por músculo y semana: 10–20, lo habitual para ganar
    /// músculo (el metaanálisis de Schoenfeld de 2017: 10 o más por semana, mejor que menos de 5).
    /// La PWA usaba 4–10, que es más bien lo justo para mantener, y daba por «te pasas» lo que
    /// era ir en lo mínimo (decisión del usuario, 2026-11-02).
    public static let weeklyReferenceRange = 10...20

    /// Si a la semana se queda por debajo de la franja.
    public func isBelowReference(weeks: Double) -> Bool {
        totalPerWeek(weeks: weeks) < Double(Self.weeklyReferenceRange.lowerBound)
    }

    /// La escala común de todas las barras, en series por semana, para que la franja caiga en el
    /// mismo sitio en cada una: el grupo mayor redondeado a la media decena de arriba, y nunca menos
    /// de la franja y otra media decena, para que su límite de arriba no quede en el borde.
    public static func scale(largestPerWeek: Double, reference: ClosedRange<Int> = weeklyReferenceRange) -> Double {
        max((largestPerWeek / 5).rounded(.up) * 5, Double(reference.upperBound + 5))
    }

    /// La escala de estos grupos, que son series de `weeks` semanas.
    public static func scale(of groups: [GroupSets], weeks: Double) -> Double {
        scale(largestPerWeek: groups.map { $0.totalPerWeek(weeks: weeks) }.max() ?? 0)
    }
}

extension TrainingData {
    /// Series por grupo muscular en las `weeks` semanas anteriores a `anchor` (incluidas las dos
    /// puntas), sin las sesiones saltadas, de más a menos series totales.
    public func groupSets(anchor: LocalDate, weeks: Int = ProgressWindow.weeks) -> [GroupSets] {
        let from = anchor.adding(days: -weeks * 7)
        return groupSets(of: history.filter { (from...anchor).contains($0.date) }, weeks: Double(weeks))
    }

    /// Las series de un grupo semana a semana, de la más antigua a la que acaba en `anchor`. Son las mismas de
    /// `groupSets`: el día de más de la ventana, que incluye las dos puntas, va en la primera.
    public func weeklySets(of group: MuscleGroup?, anchor: LocalDate, weeks: Int = ProgressWindow.weeks) -> [WeekSets] {
        (0..<weeks).reversed().map { weeksAgo in
            let end = anchor.adding(days: -weeksAgo * 7)
            let start = end.adding(days: weeksAgo == weeks - 1 ? -7 : -6)
            let sets = groupSets(of: history.filter { (start...end).contains($0.date) }, weeks: 1)
            return WeekSets(start: start, sets: sets.first { $0.group == group }?.totalSets ?? 0)
        }
    }

    /// Las series por grupo de esas sesiones, que ocupan `weeks` semanas: la cuenta es la misma en
    /// Progreso y en el resumen del mes.
    func groupSets(of sessions: [Session], weeks: Double) -> [GroupSets] {
        struct Tally {
            var sets = 0, sessions = 0, indirectSets = 0.0
            // Por id: dos ejercicios con el mismo nombre son dos filas, no una suma.
            var exercises: [ExerciseID: (sets: Int, sessions: Int)] = [:]
            var indirect: [ExerciseID: Double] = [:]
        }
        var tallies: [MuscleGroup?: Tally] = [:]

        for session in sessions {
            for log in session.logs where !log.skipped {
                let exercise = catalog[log.exerciseID]
                var direct = tallies[exercise?.group, default: Tally()]
                direct.sets += log.series
                direct.sessions += 1
                direct.exercises[log.exerciseID, default: (0, 0)].sets += log.series
                direct.exercises[log.exerciseID, default: (0, 0)].sessions += 1
                tallies[exercise?.group] = direct
                for secondary in SecondaryGroups.resolve(exercise, id: log.exerciseID) {
                    let contribution = Double(log.series) * SecondaryGroups.indirectFraction
                    tallies[secondary, default: Tally()].indirectSets += contribution
                    tallies[secondary, default: Tally()].indirect[log.exerciseID, default: 0] += contribution
                }
            }
        }

        return tallies.map { group, tally in
            GroupSets(
                group: group, sets: tally.sets, indirectSets: tally.indirectSets, sessions: tally.sessions,
                setsPerWeek: Double(tally.sets) / weeks,
                exercises: tally.exercises
                    .map {
                        ExerciseSets(exerciseID: $0.key, name: catalog.name(of: $0.key), sets: $0.value.sets, sessions: $0.value.sessions,
                                     setsPerWeek: Double($0.value.sets) / weeks)
                    }
                    .sorted { $0.sets != $1.sets ? $0.sets > $1.sets : SpanishCollation.precedes($0.name, $1.name) },
                indirect: tally.indirect.map { IndirectSets(exerciseID: $0.key, name: catalog.name(of: $0.key), sets: $0.value) }
                    .sorted { $0.sets != $1.sets ? $0.sets > $1.sets : SpanishCollation.precedes($0.name, $1.name) }
            )
        }.sorted { a, b in
            // A igualdad de series, por grupo; los sin grupo, delante (en la PWA, "(sin grupo)" iba
            // antes que las letras).
            guard a.totalSets == b.totalSets else { return a.totalSets > b.totalSets }
            switch (a.group, b.group) {
            case (nil, nil): return false
            case (nil, _): return true
            case (_, nil): return false
            case let (a?, b?): return SpanishCollation.precedes(a.rawValue, b.rawValue)
            }
        }
    }
}
