import Domain
import Presentation
import Testing

/// Los papeles de Progreso (#137), en todos los aspectos.
@Suite("Aspecto de Progreso")
struct LookProgressTests {
    // Lo que no es texto pide 3:1 (WCAG).
    @Test("la barra de un grupo se distingue de su fondo, y las directas de las indirectas", arguments: Look.all)
    func groupBar(look: Look) {
        let bar = look.groupBar
        let track = bar.track.rgb.over(look.surface, opacity: bar.track.opacity)
        let indirect = bar.indirect.rgb.over(track, opacity: bar.indirect.opacity)
        #expect(bar.direct.contrast(with: track) >= 3)
        #expect(indirect.contrast(with: track) >= 3)
        #expect(bar.direct.contrast(with: indirect) >= 1.5)
    }

    @Test("las series que no llegan al mínimo se distinguen, y se leen sobre la tarjeta", arguments: Look.all)
    func setsPerWeek(look: Look) {
        let colors = [true, false].map(look.setsPerWeek)
        #expect(Set(colors).count == 2)
        #expect(colors.allSatisfy { $0.contrast(with: look.surface) >= 4.5 })
    }

    @Test("la cifra de cada semana se lee dentro de su barra, y la de ahora destaca", arguments: Look.all)
    func weekBar(look: Look) {
        let fills = [true, false].map { isCurrent in
            let bar = look.weekBar(isCurrent: isCurrent)
            let fill = bar.fill.rgb.over(look.surface, opacity: bar.fill.opacity)
            #expect(bar.text.contrast(with: fill) >= 4.5)
            return fill
        }
        #expect(fills[0].contrast(with: fills[1]) >= 1.5)
    }

    @Test("la barra de un ejercicio se ve sobre el fondo, también la de uno sin día", arguments: Look.all)
    func exerciseBar(look: Look) {
        let days: [RoutineTint?] = RoutineTint.allCases + [nil]
        for day in days {
            for isIndirect in [false, true] {
                let bar = look.exerciseBar(day, isIndirect: isIndirect)
                #expect(bar.rgb.over(look.background, opacity: bar.opacity).contrast(with: look.background) >= 3)
            }
        }
        #expect(Set(days.map { look.exerciseBar($0, isIndirect: false) }).count == days.count)
    }

    @Test("cada estado de un ejercicio tiene su color, y se ve sobre la tarjeta", arguments: Look.all)
    func status(look: Look) {
        let colors = [ProgressStatus.progressing, .stalled, .noTrack].map(look.status)
        #expect(Set(colors).count == 3)
        #expect(colors.allSatisfy { $0.contrast(with: look.surface) >= 4.5 })
    }
}
