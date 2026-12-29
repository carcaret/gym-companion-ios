import Domain
import Foundation

/// Cómo se escribe una rutina.
public enum RoutineText {
    /// «Día 1», de «Full Body - Día 1»: lo que va detrás del último « - »; sin él, el nombre entero.
    public static func shortName(_ name: String) -> String {
        guard let separator = name.range(of: " - ", options: .backwards) else { return name }
        let short = name[separator.upperBound...].trimmingCharacters(in: .whitespaces)
        return short.isEmpty ? name : short
    }
}

public extension [Routine] {
    /// El nombre corto de una rutina; de una que ya no existe, su id.
    func shortName(of routine: RoutineID) -> String { RoutineText.shortName(name(of: routine)) }

    /// El color de una rutina, por su posición entre estas (`RoutineTint.of`).
    func tint(of routine: RoutineID) -> RoutineTint? { RoutineTint.of(routine, in: map(\.id)) }
}
