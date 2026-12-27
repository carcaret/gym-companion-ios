import SwiftUI

/// Los trozos de una fila que ya hacen algo al mantenerlos pulsados (el menú de una serie), en la
/// pantalla. Ahí la fila no se levanta: sin esto, el menú y ordenar salían a la vez, porque el
/// reconocedor de ordenar convive a propósito con los botones de la fila (2026-12-27).
@MainActor
final class HoldAreas {
    private struct Area {
        var frame = CGRect.null
        var isActive = false
    }

    private var areas: [UUID: Area] = [:]

    func place(_ id: UUID, at frame: CGRect) {
        areas[id, default: Area()].frame = frame
    }

    func activate(_ id: UUID, _ isActive: Bool) {
        areas[id, default: Area()].isActive = isActive
    }

    func remove(_ id: UUID) {
        areas[id] = nil
    }

    /// `point`, en la pantalla (`.global`).
    func contains(_ point: CGPoint) -> Bool {
        areas.values.contains { $0.isActive && $0.frame.contains(point) }
    }
}

extension EnvironmentValues {
    /// Los de la fila en la que se está; `nil` fuera de una que se arrastre.
    @Entry var holdAreas: HoldAreas?
}

extension View {
    /// Mantener esto pulsado no levanta su fila. `isActive`: un campo de texto, solo mientras se escribe
    /// en él, que es cuando mantenerlo pulsado mueve el cursor.
    func keepsOwnHold(_ isActive: Bool = true) -> some View {
        modifier(KeepsOwnHold(isActive: isActive))
    }
}

private struct KeepsOwnHold: ViewModifier {
    @Environment(\.holdAreas) private var areas
    let isActive: Bool
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { areas?.place(id, at: $0) }
            .onChange(of: isActive, initial: true) { areas?.activate(id, isActive) }
            .onDisappear { areas?.remove(id) }
    }
}
