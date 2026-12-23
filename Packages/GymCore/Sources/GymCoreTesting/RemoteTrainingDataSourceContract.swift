import Application
import Domain
import Testing

/// Lo que cualquier `RemoteTrainingDataSource` tiene que cumplir, con las reglas del `sha` de la
/// API de contenidos de GitHub. `makeSource` da un remoto vacío (sin fichero).
public enum RemoteTrainingDataSourceContract: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case missingIs404 = "sin fichero, leer dice que no existe"
    case createsAndReads = "subir sin versión crea el fichero y se lee igual"
    case replacesCurrent = "subir encima de la versión actual la sustituye"
    case staleIsConflict = "subir encima de una versión vieja es un conflicto"
    case missingVersionIsConflict = "subir sin versión encima de un fichero que existe es un conflicto"
    case announcesVersion = "antes de subir anuncia la versión que tendrá lo subido, también si acaba en conflicto"
    case largeFile = "un fichero de más de 1 MB se lee igual y se sustituye encima de su versión"

    public var testDescription: String { rawValue }

    public func verify(makeSource: () throws -> (any RemoteTrainingDataSource, SyncLocation, String)) async throws {
        let (source, location, token) = try makeSource()
        let sample = Self.sample
        let day = LocalDate(year: 2026, month: 10, day: 25)!
        switch self {
        case .missingIs404:
            await #expect(throws: RemoteError.notFound) { try await source.fetch(location, token: token) }
        case .createsAndReads:
            let version = try await source.push(sample, to: location, token: token, replacing: nil, on: day)
            #expect(try await source.fetch(location, token: token) == RemoteSnapshot(data: sample, version: version))
        case .replacesCurrent:
            let first = try await source.push(TrainingData(), to: location, token: token, replacing: nil, on: day)
            let second = try await source.push(sample, to: location, token: token, replacing: first, on: day)
            #expect(second != first)
            #expect(try await source.fetch(location, token: token) == RemoteSnapshot(data: sample, version: second))
        case .staleIsConflict:
            let first = try await source.push(TrainingData(), to: location, token: token, replacing: nil, on: day)
            _ = try await source.push(sample, to: location, token: token, replacing: first, on: day)
            await #expect(throws: RemoteError.conflict) {
                try await source.push(TrainingData(), to: location, token: token, replacing: first, on: day)
            }
            #expect(try await source.fetch(location, token: token).data == sample)
        case .missingVersionIsConflict:
            _ = try await source.push(sample, to: location, token: token, replacing: nil, on: day)
            await #expect(throws: RemoteError.conflict) {
                try await source.push(TrainingData(), to: location, token: token, replacing: nil, on: day)
            }
        case .announcesVersion:
            let announced = AnnouncedVersions()
            let first = try await source.push(sample, to: location, token: token, replacing: nil, on: day) { await announced.append($0) }
            #expect(await announced.all == [first])
            await #expect(throws: RemoteError.conflict) {
                try await source.push(TrainingData(), to: location, token: token, replacing: nil, on: day) { await announced.append($0) }
            }
            #expect(await announced.all.count == 2)
        case .largeFile:
            let version = try await source.push(Self.large, to: location, token: token, replacing: nil, on: day)
            #expect(try await source.fetch(location, token: token) == RemoteSnapshot(data: Self.large, version: version))
            let replaced = try await source.push(sample, to: location, token: token, replacing: version, on: day)
            #expect(try await source.fetch(location, token: token) == RemoteSnapshot(data: sample, version: replaced))
        }
    }

    /// Más de 1 MB, como el `db.json` dentro de unos años: `sample` con una sesión al día durante
    /// once años. Por encima de 1 MB, la API de contenidos de GitHub no da el contenido.
    public static let large: TrainingData = {
        var large = sample
        let first = LocalDate(year: 2018, month: 1, day: 1)!
        large.history = (0..<4000).map { day in
            Session(date: first.adding(days: day), routineID: "DIA1", completed: true, logs: [
                ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10, 9, 8], weight: 50 + Double(day % 20)),
                ExerciseLog(exerciseID: "curl", series: 3, targetReps: 12, actualReps: [12, 12, 11], weight: 12.5),
            ])
        }
        return large
    }()

    /// `TrainingDataStoreContract.sample` con lo que el `db.json` de la PWA puede guardar: las
    /// rutinas DIA1–DIA3 con su nombre y en su orden, y las demás detrás con el id por nombre.
    public static let sample: TrainingData = {
        var sample = TrainingDataStoreContract.sample
        sample.routines = [
            Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca", "curl"]),
            Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["sin_grupo"]),
            Routine(id: "EXTRA", name: "EXTRA", exerciseIDs: []),
        ]
        return sample
    }()
}
