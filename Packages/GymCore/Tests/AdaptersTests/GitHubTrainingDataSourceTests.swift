import Adapters
import Application
import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GymCoreTesting
import Testing

@Suite("Adaptador de GitHub (API de contenidos)")
struct GitHubTrainingDataSourceTests {
    private let location = SyncLocation(repository: "u/r", branch: "main", path: "datos/db.json")

    @Test(arguments: RemoteTrainingDataSourceContract.allCases)
    func contract(_ check: RemoteTrainingDataSourceContract) async throws {
        try await check.verify(makeSource: {
            (GitHubTrainingDataSource(transport: FakeGitHubServer()), SyncLocation(repository: "u/r", branch: "main", path: "db.json"), "ghp_test")
        })
    }

    @Test("GET a la API de contenidos con la rama, el token y la cabecera de la v3")
    func getRequest() async throws {
        let server = FakeGitHubServer()
        await server.store(PWAFormat.json(from: TrainingData()), at: "datos/db.json")
        _ = try await GitHubTrainingDataSource(transport: server).fetch(location, token: "ghp_secreto")
        let request = try #require(await server.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://api.github.com/repos/u/r/contents/datos/db.json?ref=main")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer ghp_secreto")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/vnd.github.v3+json")
    }

    @Test("PUT con el db.json de la PWA en base64, la rama, el mensaje y el sha")
    func putRequest() async throws {
        let server = FakeGitHubServer()
        let version = try await GitHubTrainingDataSource(transport: server)
            .push(TrainingDataStoreContract.sample, to: location, token: "ghp_secreto", replacing: nil, on: LocalDate(year: 2026, month: 10, day: 25)!)
        let request = try #require(await server.requests.last)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.absoluteString == "https://api.github.com/repos/u/r/contents/datos/db.json")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer ghp_secreto")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let httpBody = try #require(request.httpBody)
        let body = try #require(JSONValue(parsing: httpBody))
        #expect(body["branch"] == "main")
        #expect(body["message"] == "Gym Companion update 2026-10-25")
        #expect(body["sha"] == nil)
        guard case .string(let content)? = body["content"] else { Issue.record("sin content"); return }
        #expect(Data(base64Encoded: content) == PWAFormat.json(from: TrainingDataStoreContract.sample))

        _ = try await GitHubTrainingDataSource(transport: server)
            .push(TrainingData(), to: location, token: "ghp_secreto", replacing: version, on: LocalDate(year: 2026, month: 10, day: 25)!)
        let secondBody = try #require(await server.requests.last?.httpBody)
        let second = try #require(JSONValue(parsing: secondBody))
        #expect(second["sha"] == .string(version.rawValue))
    }

    @Test("un db.json de más de 1 MB: la API de contenidos da solo el sha y el contenido sale de su blob, en bruto")
    func largeFile() async throws {
        let large = PWAFormat.json(from: RemoteTrainingDataSourceContract.large)
        #expect(large.count > FakeGitHubServer.contentsLimit)
        let server = FakeGitHubServer()
        await server.store(large, at: "datos/db.json")
        let snapshot = try await GitHubTrainingDataSource(transport: server).fetch(location, token: "ghp_secreto")
        #expect(snapshot.data == RemoteTrainingDataSourceContract.large)
        let requests = await server.requests
        #expect(requests.map { $0.url?.absoluteString } == [
            "https://api.github.com/repos/u/r/contents/datos/db.json?ref=main",
            "https://api.github.com/repos/u/r/git/blobs/\(snapshot.version.rawValue)",
        ])
        #expect(requests.last?.value(forHTTPHeaderField: "Accept") == "application/vnd.github.raw+json")
        #expect(requests.last?.value(forHTTPHeaderField: "Authorization") == "Bearer ghp_secreto")
    }

    @Test("hasta 1 MB, una sola petición: el contenido y el sha llegan juntos")
    func smallFileOneRequest() async throws {
        let server = FakeGitHubServer()
        await server.store(PWAFormat.json(from: TrainingData()), at: "datos/db.json")
        _ = try await GitHubTrainingDataSource(transport: server).fetch(location, token: "t")
        #expect(await server.requests.count == 1)
    }

    @Test("un fichero grande cuyo blob no es JSON, o que no se puede leer, no se aplica")
    func largeFileErrors() async {
        let contents = #"{"content": "", "sha": "s", "encoding": "none"}"#
        let notJSON = GitHubTrainingDataSource(transport: RoutedTransport(contents: contents, blob: (200, "{corrupto")))
        await #expect(throws: RemoteError.invalidContent) { try await notJSON.fetch(location, token: "t") }
        let gone = GitHubTrainingDataSource(transport: RoutedTransport(contents: contents, blob: (404, #"{"message":"Not Found"}"#)))
        await #expect(throws: RemoteError.notFound) { try await gone.fetch(location, token: "t") }
    }

    @Test("códigos de error: 409 y 422 son conflicto; los demás, su código")
    func statuses() async throws {
        let source = { (status: Int) in GitHubTrainingDataSource(transport: CannedTransport(status: status, body: #"{"message":"x"}"#)) }
        for status in [409, 422] {
            await #expect(throws: RemoteError.conflict) {
                try await source(status).push(TrainingData(), to: location, token: "t", replacing: nil, on: LocalDate(year: 2026, month: 10, day: 25)!)
            }
        }
        await #expect(throws: RemoteError.unauthorized) { try await source(401).fetch(location, token: "t") }
        await #expect(throws: RemoteError.unauthorized) { try await source(403).fetch(location, token: "t") }
        await #expect(throws: RemoteError.notFound) { try await source(404).fetch(location, token: "t") }
        await #expect(throws: RemoteError.failed(status: 500)) {
            try await source(500).push(TrainingData(), to: location, token: "t", replacing: nil, on: LocalDate(year: 2026, month: 10, day: 25)!)
        }
    }

    @Test("sin red, inaccesible")
    func unreachable() async {
        let source = GitHubTrainingDataSource(transport: CannedTransport(failure: URLError(.notConnectedToInternet)))
        await #expect(throws: RemoteError.unreachable) { try await source.fetch(location, token: "t") }
        await #expect(throws: RemoteError.unreachable) {
            try await source.push(TrainingData(), to: location, token: "t", replacing: nil, on: LocalDate(year: 2026, month: 10, day: 25)!)
        }
    }

    @Test("un contenido que no es un db.json válido no se aplica")
    func invalidContent() async {
        let corrupt = Data("{corrupto".utf8).base64EncodedString()
        let noHistory = Data(#"{"exercises": {}}"#.utf8).base64EncodedString()
        for content in [corrupt, noHistory] {
            let source = GitHubTrainingDataSource(transport: CannedTransport(status: 200, body: #"{"content": "\#(content)", "sha": "s", "encoding": "base64"}"#))
            await #expect(throws: RemoteError.invalidContent) { try await source.fetch(location, token: "t") }
        }
        let html = GitHubTrainingDataSource(transport: CannedTransport(status: 200, body: "<html>"))
        await #expect(throws: RemoteError.invalidContent) { try await html.fetch(location, token: "t") }
    }
}

/// Respuesta fija, o un fallo de red.
private struct CannedTransport: HTTPTransport {
    var status = 200
    var body = ""
    var failure: URLError?

    func send(_ request: URLRequest) async throws -> (Data, Int) {
        if let failure { throw failure }
        return (Data(body.utf8), status)
    }
}

/// La API de contenidos da `contents`; la de blobs, `blob`.
private struct RoutedTransport: HTTPTransport {
    var contents: String
    var blob: (status: Int, body: String)

    func send(_ request: URLRequest) async throws -> (Data, Int) {
        if request.url?.path.contains("/git/blobs/") == true { return (Data(blob.body.utf8), blob.status) }
        return (Data(contents.utf8), 200)
    }
}
