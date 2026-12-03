import SwiftUI

/// PRUEBA DE DISEÑO (rama `diseno-tira`, no va a master): la historia de un ejercicio en la tarjeta,
/// de tres formas, para compararlas en las capturas del CI. Se elige al arrancar con
/// `-tira <nombre>`; sin él, las barras de ahora.
enum StripDesign: String {
    /// Las barras de reps con la raya del objetivo (lo que hay en master).
    case barras
    /// Sin gráfica: las últimas sesiones, en filas alineadas con las series de hoy.
    case historia
    /// Una pila de pastillas por sesión, una por serie, que se llena hasta el objetivo.
    case pilas

    static var launch: StripDesign {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-tira"), arguments.indices.contains(index + 1) else { return .barras }
        return StripDesign(rawValue: arguments[index + 1]) ?? .barras
    }
}

extension EnvironmentValues {
    @Entry var stripDesign: StripDesign = .barras
}

/// PRUEBA DE DISEÑO: con `-pantalla tarjeta` (y `-demo`), la app arranca con el entreno del Día 1
/// empezado y el press banca abierto, para que el CI saque la captura con `simctl`.
enum DesignScreen: String {
    case tarjeta, foco

    static var launch: DesignScreen? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-pantalla"), arguments.indices.contains(index + 1) else { return nil }
        return DesignScreen(rawValue: arguments[index + 1])
    }

    @MainActor
    func open(in root: CompositionRoot) async {
        root.today.select("DIA1")
        await root.today.start()
        root.today.toggleCard("press_banca")
        if self == .foco { root.today.focusSeries(2, at: 0) }
    }
}
