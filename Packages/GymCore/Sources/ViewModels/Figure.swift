/// Una cifra destacada de una pantalla: el número en grande y su etiqueta; `phrase`, para VoiceOver.
public struct Figure: Hashable, Sendable {
    public let value: String
    public let label: String
    public let phrase: String

    /// Sin `phrase`, se leen las dos: "60 kg, tu peso más alto".
    public init(value: String, label: String, phrase: String? = nil) {
        self.value = value
        self.label = label
        self.phrase = phrase ?? "\(value), \(label)"
    }
}
