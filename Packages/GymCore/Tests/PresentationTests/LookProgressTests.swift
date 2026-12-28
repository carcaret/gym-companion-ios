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

    @Test("cada estado de un ejercicio tiene su color, y se ve sobre la tarjeta", arguments: Look.all)
    func status(look: Look) {
        let colors = [ProgressStatus.progressing, .stalled, .noTrack].map(look.status)
        #expect(Set(colors).count == 3)
        #expect(colors.allSatisfy { $0.contrast(with: look.surface) >= 4.5 })
    }
}
