import Adapters
import Application
import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import GymCoreTesting
import Testing

@Suite("Las subidas a GitHub van de una en una", .timeLimit(.minutes(1)))
struct GitHubUploadQueueTests {
    @Test("el db.json y el salud.json a la vez: el segundo PUT espera a que acabe el primero")
    func trainingAndHealthDoNotOverlap() async throws {
        let transport = OverlapDetectingTransport(server: FakeGitHubServer())
        let uploads = GitHubUploadQueue()
        let training = GitHubTrainingDataSource(transport: transport, uploads: uploads)
        let health = GitHubHealthRecordStore(transport: transport, uploads: uploads)
        let day = LocalDate(year: 2026, month: 12, day: 22)!
        async let first = training.push(SyncFixtures.base, to: SyncLocation(repository: "u/r", branch: "master", path: "db.json"),
                                        token: "t", replacing: nil, on: day)
        async let second = health.push(HealthFixtures.record, to: SyncLocation(repository: "u/r", branch: "master", path: "salud.json"),
                                       token: "t", replacing: nil, on: day)
        _ = try await (first, second)
        #expect(await transport.sent == 2)
        #expect(await !transport.overlapped)
    }
}

/// Como GitHub, tarda un poco en responder, y apunta si le llega una petición con otra a medias.
private actor OverlapDetectingTransport: HTTPTransport {
    private let server: FakeGitHubServer
    private var inFlight = 0
    private(set) var sent = 0
    private(set) var overlapped = false

    init(server: FakeGitHubServer) { self.server = server }

    func send(_ request: URLRequest) async throws -> (Data, Int) {
        sent += 1
        inFlight += 1
        if inFlight > 1 { overlapped = true }
        defer { inFlight -= 1 }
        try await Task.sleep(for: .milliseconds(50))
        return try await server.send(request)
    }
}
