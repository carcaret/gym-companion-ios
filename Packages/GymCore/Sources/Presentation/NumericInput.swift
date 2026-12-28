import Domain

/// Números tecleados en los campos del entreno.
public enum NumericInput {
    /// Como `parseFloat` de la PWA: el número del principio del texto (ignorando espacios
    /// delante y lo que venga detrás), o `nil` si no empieza por un número. Admite coma decimal,
    /// que es lo que escribe el teclado numérico de iOS en español.
    public static func decimal(_ text: String) -> Double? {
        var rest = Substring(text.drop(while: \.isWhitespace))
        let sign = takeSign(&rest)
        let whole = takeDigits(&rest)
        var fraction = ""
        if let separator = rest.first, separator == "." || separator == "," {
            rest.removeFirst()
            fraction = takeDigits(&rest)
        }
        guard !whole.isEmpty || !fraction.isEmpty else { return nil }
        return Double("\(sign)\(whole.isEmpty ? "0" : whole).\(fraction.isEmpty ? "0" : fraction)")
    }

    /// Como `parseInt` de la PWA: el entero del principio, o `nil`.
    public static func integer(_ text: String) -> Int? {
        var rest = Substring(text.drop(while: \.isWhitespace))
        let sign = takeSign(&rest)
        return Int(sign + takeDigits(&rest))
    }

    private static func takeSign(_ text: inout Substring) -> String {
        guard let first = text.first, first == "-" || first == "+" else { return "" }
        text.removeFirst()
        return String(first)
    }

    private static func takeDigits(_ text: inout Substring) -> String {
        let digits = text.prefix { $0.isASCII && $0.isNumber }
        text.removeFirst(digits.count)
        return String(digits)
    }
}

extension ExerciseLog {
    /// Valor tecleado en el peso (ilegible = 0) o en las reps de una serie.
    public mutating func set(_ parameter: LogParameter, text: String) {
        switch parameter {
        case .weight:
            setWeight(to: NumericInput.decimal(text) ?? 0)
        case .reps(let index):
            guard seriesReps.indices.contains(index) else { return }
            setRep(at: index, text: text)
        }
    }

    /// Reps tecleadas en una serie; vacío o ilegible deja la serie sin rellenar. Un 0 tecleado se queda
    /// en 0 (una serie fallida): solo el − la quita.
    public mutating func setRep(at index: Int, text: String) {
        setRep(at: index, to: NumericInput.integer(text))
    }
}
