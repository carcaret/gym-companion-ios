import Application
import Domain

/// Lo que se escribe en los ajustes de sincronización: dónde está el `db.json` de GitHub y el token.
public struct SyncForm: Hashable, Sendable {
    public var repository: String
    public var branch: String
    public var path: String
    public var token: String

    public init(repository: String = "", branch: String = "", path: String = "", token: String = "") {
        self.repository = repository
        self.branch = branch
        self.path = path
        self.token = token
    }

    /// Lo guardado; sin configurar, vacío.
    init(location: SyncLocation?, token: String?) {
        self.init(repository: location?.repository ?? "", branch: location?.branch ?? "", path: location?.path ?? "", token: token ?? "")
    }

    /// Dónde y con qué token, sin contar los espacios. Rama y ruta vacías toman las de siempre (`master`,
    /// `db.json`); sin repo o sin token no hay nada que guardar ni probar.
    var target: (location: SyncLocation, token: String)? {
        guard let repository = Self.trimmed(repository), let token = Self.trimmed(token) else { return nil }
        let location = SyncLocation(repository: repository, branch: Self.trimmed(branch) ?? SyncLocation.defaultBranch,
                                    path: Self.trimmed(path) ?? SyncLocation.defaultPath)
        return (location, token)
    }

    private static func trimmed(_ text: String) -> String? {
        let result = text.trimmingWhitespace()
        return result.isEmpty ? nil : result
    }
}
