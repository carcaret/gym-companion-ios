/// Una cifra destacada de una pantalla: el número en grande y su etiqueta; `phrase`, para VoiceOver.
public struct Figure: Hashable, Sendable {
    public let value: String
    public let label: String
    public let phrase: String
}
