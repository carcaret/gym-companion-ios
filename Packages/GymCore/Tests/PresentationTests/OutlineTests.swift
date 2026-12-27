import Presentation
import Testing

/// La lectura de los trazados SVG del dibujo del cuerpo (#130): solo M, L, H, V, C y Z absolutos.
@Suite("Trazados SVG")
struct OutlineTests {
    typealias Point = Outline.Point

    @Test("cada comando, con H y V desde el punto en el que se está")
    func commands() {
        #expect(Outline(svg: "M1 2L3 4H5V6C7 8 9 10 11 12Z")?.commands == [
            .move(Point(x: 1, y: 2)),
            .line(Point(x: 3, y: 4)),
            .line(Point(x: 5, y: 4)),
            .line(Point(x: 5, y: 6)),
            .curve(Point(x: 11, y: 12), control1: Point(x: 7, y: 8), control2: Point(x: 9, y: 10)),
            .close,
        ])
    }

    @Test("un comando se repite sin volver a escribir su letra")
    func repeated() {
        #expect(Outline(svg: "M0 0C1 1 2 2 3 3 4 4 5 5 6 6") == Outline(svg: "M0 0C1 1 2 2 3 3C4 4 5 5 6 6"))
        #expect(Outline(svg: "M0 0L1 1 2 2") == Outline(svg: "M0 0L1 1L2 2"))
    }

    @Test("números negativos y con decimales, separados por espacios o comas")
    func numbers() {
        #expect(Outline(svg: "M-1.5,2.25 L 3 , -4")?.commands == [.move(Point(x: -1.5, y: 2.25)), .line(Point(x: 3, y: -4))])
    }

    @Test("lo que no se lee entero no se dibuja a medias",
          arguments: ["", "1 2", "L1 2", "M1", "M1 2L3", "M0 0C1 1 2 2 3", "M0 0Q1 1 2 2", "M0 0l1 1", "M0 0Z5", "M0 0L1 a", "M0 0 1 1"])
    func incomplete(svg: String) {
        #expect(Outline(svg: svg) == nil)
    }
}
