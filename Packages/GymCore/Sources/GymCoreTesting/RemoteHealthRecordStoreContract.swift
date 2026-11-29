import Application
import Domain
import Testing

/// Lo que cualquier `RemoteHealthRecordStore` tiene que cumplir, con las reglas del `sha` de la
/// API de contenidos de GitHub. `makeStore` da un remoto vacío (sin fichero).
public enum RemoteHealthRecordStoreContract: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case missingIs404 = "sin fichero, leer dice que no existe"
    case createsAndReads = "subir sin versión crea el fichero y se lee igual"
    case replacesCurrent = "subir encima de la versión actual la sustituye"
    case staleIsConflict = "subir encima de una versión vieja es un conflicto"
    case missingVersionIsConflict = "subir sin versión encima de un fichero que existe es un conflicto"
    case largeFile = "un fichero de más de 1 MB se lee igual y se sustituye encima de su versión"

    public var testDescription: String { rawValue }

    public func verify(makeStore: () throws -> (any RemoteHealthRecordStore, SyncLocation, String)) async throws {
        let (store, location, token) = try makeStore()
        let sample = Self.sample
        let day = LocalDate(year: 2026, month: 11, day: 1)!
        switch self {
        case .missingIs404:
            await #expect(throws: RemoteError.notFound) { try await store.fetch(location, token: token) }
        case .createsAndReads:
            let version = try await store.push(sample, to: location, token: token, replacing: nil, on: day)
            #expect(try await store.fetch(location, token: token) == RemoteHealthSnapshot(record: sample, version: version))
        case .replacesCurrent:
            let first = try await store.push(HealthRecord(), to: location, token: token, replacing: nil, on: day)
            let second = try await store.push(sample, to: location, token: token, replacing: first, on: day)
            #expect(second != first)
            #expect(try await store.fetch(location, token: token) == RemoteHealthSnapshot(record: sample, version: second))
        case .staleIsConflict:
            let first = try await store.push(HealthRecord(), to: location, token: token, replacing: nil, on: day)
            _ = try await store.push(sample, to: location, token: token, replacing: first, on: day)
            await #expect(throws: RemoteError.conflict) {
                try await store.push(HealthRecord(), to: location, token: token, replacing: first, on: day)
            }
            #expect(try await store.fetch(location, token: token).record == sample)
        case .missingVersionIsConflict:
            _ = try await store.push(sample, to: location, token: token, replacing: nil, on: day)
            await #expect(throws: RemoteError.conflict) {
                try await store.push(HealthRecord(), to: location, token: token, replacing: nil, on: day)
            }
        case .largeFile:
            let version = try await store.push(Self.large, to: location, token: token, replacing: nil, on: day)
            #expect(try await store.fetch(location, token: token) == RemoteHealthSnapshot(record: Self.large, version: version))
            let replaced = try await store.push(sample, to: location, token: token, replacing: version, on: day)
            #expect(try await store.fetch(location, token: token) == RemoteHealthSnapshot(record: sample, version: replaced))
        }
    }

    /// Más de 1 MB: una medida de cintura cada hora durante más de dos años. Por encima de 1 MB, la
    /// API de contenidos de GitHub no da el contenido.
    public static let large = HealthRecord(waist: (0..<20_000).map { hour in
        WaistMeasurement(id: "c\(hour)", time: .instant(Instant(secondsSinceEpoch: 1_735_689_600 + hour * 3600, utcOffsetSeconds: 3600)),
                         centimeters: 80 + Double(hour % 50) / 10)
    })

    /// Un poco de todo lo que guarda: una báscula con aparato y otra sin él (con un peso de día
    /// entero), pesajes completos y a medias, cintura y nutrición con y sin macros, estatura,
    /// actividad, una noche con fases y otra sin ellas, FC en reposo, VFC y el perfil.
    public static let sample: HealthRecord = HealthFixtures.record
}
