import AppIntents

/// «Descansar» o «Seguir» en la pantalla de bloqueo y en la Dynamic Island. iOS lo ejecuta en la app, sin
/// abrirla y arrancándola si hace falta: la extensión solo lo pone en el botón.
struct RestIntent: LiveActivityIntent {
    // Obligatorio y escrito aquí: Xcode lo lee al compilar. No sale en ningún sitio, porque la acción no se
    // ofrece en Atajos.
    static let title: LocalizedStringResource = "Descansar"
    static let isDiscoverable = false

    /// Lo que hace el botón: lo pone la app al arrancar.
    @MainActor static var setResting: (@MainActor (Bool) async -> Void)?

    /// Lo que dice el botón: empezar el descanso (`true`) o terminarlo.
    @Parameter(title: "Descansando") var isResting: Bool

    init() {}

    init(isResting: Bool) {
        self.isResting = isResting
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        await Self.setResting?(isResting)
        return .result()
    }
}
