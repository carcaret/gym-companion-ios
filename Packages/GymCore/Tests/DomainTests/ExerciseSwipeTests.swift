import Domain
import Testing

// Pasar de ejercicio con el dedo durante la serie, sin la corona (decisión del usuario, 2026-12-30).
@Suite("Deslizar entre ejercicios en el reloj")
struct ExerciseSwipeTests {
    @Test("hacia arriba, el siguiente; hacia abajo, el anterior")
    func vertical() {
        #expect(ExerciseSwipe.step(horizontal: 5, vertical: -60) == 1)
        #expect(ExerciseSwipe.step(horizontal: -5, vertical: 60) == -1)
    }

    @Test("de uno en uno, por largo que sea")
    func oneAtATime() {
        #expect(ExerciseSwipe.step(horizontal: 0, vertical: -400) == 1)
    }

    @Test("de lado no cambia de ejercicio")
    func sideways() {
        #expect(ExerciseSwipe.step(horizontal: 80, vertical: -40) == 0)
        #expect(ExerciseSwipe.step(horizontal: -80, vertical: 40) == 0)
    }

    @Test("un toque que se mueve un poco, tampoco")
    func tap() {
        #expect(ExerciseSwipe.step(horizontal: 0, vertical: -19) == 0)
        #expect(ExerciseSwipe.step(horizontal: 0, vertical: -20) == 1)
    }
}
