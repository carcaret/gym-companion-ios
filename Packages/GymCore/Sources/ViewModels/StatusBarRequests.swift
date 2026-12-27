import Presentation

/// Lo que pide cada pantalla para la hora y la batería. Puede haber varias a la vez (al volver
/// deslizando se ven dos): manda la última que llegó y, al irse, vuelve lo que pidió la anterior.
public struct StatusBarRequests<ID: Equatable & Sendable>: Sendable {
    private struct Request: Sendable {
        let id: ID
        var tone: StatusBarTone
    }

    private var requests: [Request] = []

    public init() {}

    /// Lo que hay que poner; `nil`, lo que ponga el sistema.
    public var tone: StatusBarTone? { requests.last?.tone }

    /// `nil` retira lo pedido por `id`.
    public mutating func set(_ tone: StatusBarTone?, for id: ID) {
        guard let tone else { return requests.removeAll { $0.id == id } }
        if let index = requests.firstIndex(where: { $0.id == id }) {
            requests[index].tone = tone
        } else {
            requests.append(Request(id: id, tone: tone))
        }
    }
}
