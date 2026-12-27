import Domain
import Testing

// Mirar otro ejercicio con la corona mientras se descansa (#132): a los 4 segundos sin tocarla
// vuelve el que se estaba haciendo.

@Suite("Mirar otro ejercicio en el descanso")
struct ExercisePeekTests {
    @Test("sin girar la corona no se mira ninguno")
    func idle() {
        #expect(ExercisePeek().index(at: .seconds(600)) == nil)
    }

    @Test("se ve el que se mira y, a los 4 segundos, deja de verse")
    func expires() {
        var peek = ExercisePeek()
        peek.look(at: 2, now: .seconds(600))
        #expect(peek.index(at: .seconds(600)) == 2)
        #expect(peek.index(at: .milliseconds(603_900)) == 2)
        #expect(peek.index(at: .seconds(604)) == nil)
    }

    @Test("cada giro vuelve a contar los 4 segundos")
    func renews() {
        var peek = ExercisePeek()
        peek.look(at: 2, now: .seconds(600))
        peek.look(at: 3, now: .seconds(603))
        #expect(peek.index(at: .seconds(606)) == 3)
        #expect(peek.index(at: .seconds(607)) == nil)
    }

    @Test("se puede dejar de mirar antes")
    func ends() {
        var peek = ExercisePeek()
        peek.look(at: 2, now: .seconds(600))
        peek.end()
        #expect(peek.index(at: .seconds(601)) == nil)
    }
}
