import Presentation
import Testing
import ViewModels

/// Quién decide si la hora y la batería van claras u oscuras cuando hay varias pantallas a la vez
/// (al volver deslizando se ven dos).
@Suite("Hora y batería")
struct StatusBarRequestsTests {
    @Test("sin pedir nada, lo que ponga el sistema")
    func none() {
        #expect(StatusBarRequests<Int>().tone == nil)
    }

    @Test("manda la última pantalla que lo pide, y al irse vuelve lo de la anterior")
    func lastWins() {
        var requests = StatusBarRequests<Int>()
        requests.set(.dark, for: 1)
        requests.set(.light, for: 2)
        #expect(requests.tone == .light)
        requests.set(nil, for: 2)
        #expect(requests.tone == .dark)
        requests.set(nil, for: 1)
        #expect(requests.tone == nil)
    }

    @Test("quien ya lo había pedido lo cambia sin perder su sitio")
    func update() {
        var requests = StatusBarRequests<Int>()
        requests.set(.dark, for: 1)
        requests.set(.dark, for: 2)
        requests.set(.light, for: 1)
        #expect(requests.tone == .dark)
        requests.set(nil, for: 2)
        #expect(requests.tone == .light)
    }
}
