import Domain

public enum UploadResult: Hashable, Sendable {
    case uploaded
    case notConfigured
    /// Hay que resolver el conflicto antes de subir.
    case conflict
    /// Sin red: no se pudo ni preguntar a GitHub.
    case unreachable
    /// GitHub respondió con un error.
    case failed

    /// Por qué no se pudo subir.
    init(_ error: RemoteError) {
        self = switch error {
        case .conflict: .conflict
        case .unreachable: .unreachable
        case .unauthorized, .notFound, .failed, .invalidContent: .failed
        }
    }
}

public enum DownloadResult: Hashable, Sendable {
    case applied(TrainingData)
    case notConfigured
    /// Sin red, con error o con un contenido que no es válido: lo local no se toca.
    case failed
}

public enum ConfigureResult: Hashable, Sendable {
    /// La app estaba vacía: se han bajado los datos de GitHub.
    case downloaded(TrainingData)
    /// La app estaba vacía y no se pudo bajar nada (se queda configurada, sin comprobar).
    case downloadFailed
    /// Los datos del iPhone ya están en GitHub (subidos, o GitHub ya tenía lo mismo).
    case uploaded
    /// GitHub tiene otros datos: el usuario elige cuáles se quedan (la PWA subía los locales encima).
    case conflict
    /// No se pudieron subir: siguen pendientes.
    case uploadFailed
    /// Hay un entreno en curso: lo del iPhone se sube (o se compara) al terminarlo.
    case waitingForWorkout
}

public enum SyncOutcome: Hashable, Sendable {
    case nothing
    case uploaded
    /// Lo remoto era distinto y no había nada pendiente: sustituye a lo local.
    case remoteApplied(TrainingData)
    case failed
}
