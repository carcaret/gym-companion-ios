import SwiftUI

/// Las casillas de las series, a lo ancho y todas iguales. Hasta seis en una fila; con más, o con letra
/// grande, en varias.
struct SeriesGrid<Box: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let count: Int
    @ViewBuilder let box: (Int) -> Box

    private static var spacing: CGFloat { 7 }

    var body: some View {
        // Sin `LazyVGrid`: en una fila de `List`, la altura tiene que saberse de una vez.
        VStack(spacing: Self.spacing) {
            ForEach(rows, id: \.first) { row in
                HStack(spacing: Self.spacing) {
                    ForEach(row, id: \.self) { series in
                        if series < count {
                            box(series)
                        } else {
                            Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                        }
                    }
                }
            }
        }
    }

    /// Las posiciones de cada fila; la última se completa con huecos, para que midan lo mismo.
    private var rows: [[Int]] {
        let columns = min(typeSize.isAccessibilitySize ? 3 : 6, count)
        guard columns > 0 else { return [] }
        return stride(from: 0, to: count, by: columns).map { Array($0..<($0 + columns)) }
    }
}
