import Foundation
import Presentation
import Testing

/// Los dos aspectos (#130): lo que se pinta en cada papel se lee (4,5:1, como en `PaletteTests`), y
/// cambiar de uno a otro solo cambia los papeles, no quién los pide.
@Suite("Aspecto de la app")
struct LookTests {
    /// Los del iPhone y los del reloj.
    static let everywhere = Look.all + Look.all.map(\.onWatch)
    /// Los tres días y sin día.
    static let days: [RoutineTint?] = RoutineTint.allCases + [nil]

    @Test("el aspecto que se usa es Sobrio")
    func current() {
        #expect(Look.current == .sobrio)
    }

    /// El sistema pinta con él las pestañas, los interruptores y las alertas, y no lo puede leer de `Look`.
    @Test("el color de acento de los Assets es el del aspecto que se usa")
    func accentColorAsset() throws {
        struct Asset: Decodable {
            struct Entry: Decodable { let color: Value }
            struct Value: Decodable { let components: [String: String] }
            let colors: [Entry]
        }
        let root = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        let file = root.appendingPathComponent("App/Assets.xcassets/AccentColor.colorset/Contents.json")
        let components = try #require(JSONDecoder().decode(Asset.self, from: Data(contentsOf: file)).colors.first?.color.components)
        let channels = ["red", "green", "blue"].map { Int((components[$0] ?? "").dropFirst(2), radix: 16) }
        #expect(channels == [Look.current.accent.r, Look.current.accent.g, Look.current.accent.b])
    }

    @Test("lo que se toca sin ser de ningún día va del color de acento, con la tinta encima", arguments: everywhere)
    func accent(look: Look) {
        #expect(look.accent == look.color(.day1))
        expectReadable(Tone(look.ink), on: look.accent, look)
    }

    @Test("cada aspecto se encuentra por su nombre, para el argumento de arranque")
    func named() {
        #expect(Look.named("sobrio") == .sobrio)
        #expect(Look.named("colorDelDia") == .colorDelDia)
        #expect(Look.named("claro") == nil)
    }

    @Test("el texto, el secundario, el de por debajo del objetivo y el color de cada día se leen sobre los tres fondos", arguments: everywhere)
    func textOnBackgrounds(look: Look) {
        for background in look.backgrounds {
            for text in [look.text, look.secondaryText, look.belowTarget] + Self.days.map(look.color) {
                expectReadable(Tone(text), on: background, look)
            }
        }
    }

    @Test("la tinta y su secundaria se leen sobre el color de cada día", arguments: everywhere)
    func inkOnDays(look: Look) {
        for day in Self.days {
            expectReadable(Tone(look.ink), on: look.color(day), look)
            expectReadable(look.secondaryInk, on: look.color(day), look)
        }
    }

    @Test("el título y el subtítulo se leen sobre la cabecera", arguments: Look.all)
    func header(look: Look) {
        for day in Self.days {
            expectReadable(Tone(look.headerTitle(day)), on: look.headerBackground(day), look)
            expectReadable(look.headerSubtitle(day), on: look.headerBackground(day), look)
        }
    }

    @Test("los botones se leen, en la cabecera y en el contenido", arguments: Look.all)
    func buttons(look: Look) {
        for day in Self.days {
            for button in [look.primaryButton(day, in: .header), look.secondaryButton(day, in: .header)] {
                expectReadable(Tone(button.text), on: button.background.over(look.headerBackground(day)), look)
            }
            for background in look.backgrounds {
                for button in [look.primaryButton(day, in: .content), look.secondaryButton(day, in: .content)] {
                    expectReadable(Tone(button.text), on: button.background.over(background), look)
                }
            }
        }
    }

    @Test("Sobrio: cabecera de superficie con el título en el color del día")
    func sobrioHeader() {
        let look = Look.sobrio
        #expect(look.headerBackground(.day1) == look.surface)
        #expect(look.headerTitle(.day1) == look.color(.day1))
        #expect(look.headerSubtitle(.day1) == Tone(look.secondaryText))
        #expect(look.primaryButton(.day1, in: .header) == ButtonTones(background: Tone(look.color(.day1)), text: look.ink))
        #expect(look.statusBar(.day1) == .light)
    }

    @Test("Color del día: cabecera del color del día con todo en tinta, y la hora oscura")
    func colorDelDiaHeader() {
        let look = Look.colorDelDia
        #expect(look.headerBackground(.day2) == look.color(.day2))
        #expect(look.headerTitle(.day2) == look.ink)
        #expect(look.headerSubtitle(.day2) == look.secondaryInk)
        #expect(look.primaryButton(.day2, in: .header) == ButtonTones(background: Tone(look.ink), text: Palette.white))
        #expect(look.statusBar(.day2) == .dark)
    }

    @Test("fuera de la cabecera, el botón principal es del color del día en los dos aspectos", arguments: Look.all)
    func contentButton(look: Look) {
        #expect(look.primaryButton(.day3, in: .content) == ButtonTones(background: Tone(look.color(.day3)), text: look.ink))
    }

    @Test("sin día, neutro: el color del texto y la cabecera de superficie", arguments: Look.all)
    func withoutDay(look: Look) {
        #expect(look.color(nil) == look.text)
        #expect(look.headerBackground(nil) == look.surface)
        #expect(look.headerTitle(nil) == look.text)
        #expect(look.statusBar(nil) == .light)
    }

    @Test("en el reloj, fondo negro y los colores de los días del reloj, con los dos aspectos", arguments: Look.all)
    func watch(look: Look) {
        #expect(look.onWatch.background == RGB(hex: 0x000000))
        #expect(RoutineTint.allCases.map(look.onWatch.color) == [RGB(hex: 0x6FA8FF), RGB(hex: 0x3ECF9A), RGB(hex: 0xF3C94B)])
        #expect(look.onWatch.surface == look.surface)
    }

    @Test("en la cabecera, el dibujo del cuerpo va con el color del título; en el contenido, con el del día", arguments: Look.all)
    func figure(look: Look) {
        #expect(look.figure(.day1, in: .header).highlight == look.headerTitle(.day1))
        #expect(look.figure(.day1, in: .content).highlight == look.color(.day1))
    }

    private func expectReadable(_ text: Tone, on background: RGB, _ look: Look) {
        let painted = text.over(background)
        #expect(painted.contrast(with: background) >= 4.5, "\(look.name): \(painted.text) sobre \(background.text)")
    }
}

private extension Tone {
    func over(_ background: RGB) -> RGB { rgb.over(background, opacity: opacity) }
}
