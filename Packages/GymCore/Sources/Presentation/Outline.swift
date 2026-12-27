/// Un trazado, como datos: lo que dibuja una cadena SVG. La vista lo pasa a `Path`.
public struct Outline: Hashable, Sendable {
    public struct Point: Hashable, Sendable {
        public let x: Double
        public let y: Double

        public init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }
    }

    public enum Command: Hashable, Sendable {
        case move(Point)
        case line(Point)
        case curve(Point, control1: Point, control2: Point)
        case close
    }

    public let commands: [Command]

    /// Lee una cadena SVG con los comandos M, L, H, V, C y Z, absolutos. `nil` si algo no se entiende
    /// o le faltan números: mejor nada que un dibujo a medias.
    public init?(svg: String) {
        var commands: [Command] = []
        var current = Point(x: 0, y: 0)
        var rest = Self.withoutSeparators(svg[...])
        while let letter = rest.first {
            // Siempre se empieza por un M.
            guard letter == "M" || !commands.isEmpty else { return nil }
            rest = Self.withoutSeparators(rest.dropFirst())
            guard let numbers = Self.numbers(in: &rest) else { return nil }
            guard let count = Self.argumentCount[letter] else { return nil }
            if count == 0 {
                guard numbers.isEmpty else { return nil }
                commands.append(.close)
                continue
            }
            // El M no se repite: sus puntos de más serían líneas, y ningún trazado lo usa.
            guard !numbers.isEmpty, numbers.count % count == 0, letter != "M" || numbers.count == count else { return nil }
            for start in stride(from: 0, to: numbers.count, by: count) {
                let n = numbers[start..<(start + count)].map { $0 }
                switch letter {
                case "M":
                    current = Point(x: n[0], y: n[1])
                    commands.append(.move(current))
                case "C":
                    current = Point(x: n[4], y: n[5])
                    commands.append(.curve(current, control1: Point(x: n[0], y: n[1]), control2: Point(x: n[2], y: n[3])))
                default:
                    current = switch letter {
                    case "H": Point(x: n[0], y: current.y)
                    case "V": Point(x: current.x, y: n[0])
                    default: Point(x: n[0], y: n[1])
                    }
                    commands.append(.line(current))
                }
            }
        }
        guard !commands.isEmpty else { return nil }
        self.commands = commands
    }

    /// Los trazados escritos en el código, que siempre se leen (lo comprueban sus tests).
    init(drawing svg: String) {
        guard let outline = Outline(svg: svg) else { preconditionFailure("Trazado sin leer: \(svg)") }
        self = outline
    }

    /// Los números que lleva cada comando.
    private static let argumentCount: [Character: Int] = ["M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "Z": 0]

    /// Los números que siguen, hasta el próximo comando. `nil` si uno está mal escrito.
    private static func numbers(in rest: inout Substring) -> [Double]? {
        var numbers: [Double] = []
        while let first = rest.first, !first.isLetter {
            let text = rest.prefix { !$0.isLetter && !isSeparator($0) }
            guard let number = Double(text) else { return nil }
            numbers.append(number)
            rest = withoutSeparators(rest.dropFirst(text.count))
        }
        return numbers
    }

    private static func isSeparator(_ character: Character) -> Bool { character == " " || character == "," }

    private static func withoutSeparators(_ text: Substring) -> Substring { text.drop(while: isSeparator) }
}
