import Presentation
import Testing

@Suite("Los días del calendario")
struct LookCalendarTests {
    @Test("un día entrenado va del color de su rutina, y el de una que ya no existe, en gris", arguments: Look.all)
    func trainedDay(look: Look) {
        #expect(look.trainedDay(.day2).background == Tone(look.color(.day2)))
        #expect(look.trainedDay(nil).background == Tone(look.secondaryText))
    }

    @Test("su número se lee", arguments: Look.all)
    func readable(look: Look) {
        for day in RoutineTint.allCases + [nil] {
            let tones = look.trainedDay(day)
            #expect(tones.text.contrast(with: tones.background.rgb) >= 4.5)
        }
    }

    /// 3:1, lo que pide Apple a lo que no es texto.
    @Test("en la rejilla del año, un día entrenado se distingue de uno sin entreno", arguments: Look.all)
    func year(look: Look) {
        for day in RoutineTint.allCases + [nil] {
            #expect(look.trainedDay(day).background.rgb.contrast(with: look.untrainedDay) >= 3)
        }
    }
}
