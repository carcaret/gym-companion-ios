import Domain

/// El color de una rutina: el de `--color-dia1..3` de la PWA, que pinta el filete de las tarjetas
/// de rutina e historial, el título y la etiqueta del día. Los colores los pone la vista.
public enum RoutineTint: Codable, Hashable, Sendable, CaseIterable {
    case day1, day2, day3

    /// DIA1, DIA2 y DIA3 tienen el de su día, como en la PWA; otra rutina, el de su posición, de
    /// tres en tres. Una rutina que ya no existe no tiene color.
    public static func of(_ routine: RoutineID, in routines: [RoutineID]) -> RoutineTint? {
        switch routine {
        case .day1: return .day1
        case .day2: return .day2
        case .day3: return .day3
        default:
            guard let index = routines.firstIndex(of: routine) else { return nil }
            return allCases[index % allCases.count]
        }
    }

    /// El de un ejercicio: el del día desde el que se abre, si está en él; si no, el de la primera
    /// rutina que lo lleva. Uno que no está en ninguna no tiene color.
    public static func of(exercise: ExerciseID, from routine: RoutineID?, in routines: [Routine]) -> RoutineTint? {
        let own = routines.filter { $0.exerciseIDs.contains(exercise) }
        return (own.first { $0.id == routine } ?? own.first).flatMap { of($0.id, in: routines.map(\.id)) }
    }
}
