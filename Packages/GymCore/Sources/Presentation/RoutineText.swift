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
