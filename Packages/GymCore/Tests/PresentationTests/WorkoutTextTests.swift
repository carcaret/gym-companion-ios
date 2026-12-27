import Domain
import Presentation
import Testing

/// Los textos del entreno en curso (#135).
@Suite("Textos del entreno en curso")
struct WorkoutTextTests {
    @Test("debajo del título: el tiempo, los ejercicios y si hay récord")
    func status() {
        #expect(WorkoutText.status(elapsed: .seconds(1421), exercises: 7, hasRecord: false) == "23:41 · 7 ejercicios")
        #expect(WorkoutText.status(elapsed: .seconds(5), exercises: 1, hasRecord: true) == "0:05 · 1 ejercicio · récord")
    }

    @Test("sin saber cuándo empezó, solo los ejercicios; vacío, lo dice")
    func unknownStart() {
        #expect(WorkoutText.status(elapsed: nil, exercises: 7, hasRecord: false) == "7 ejercicios")
        #expect(WorkoutText.status(elapsed: nil, exercises: 0, hasRecord: false) == "Sin ejercicios")
    }

    @Test("el descanso a cero, contando y cumplido")
    func rest() {
        #expect(WorkoutText.restTitle(.idle) == "Descanso")
        #expect(WorkoutText.restDetail(.idle) == "1:30 entre series")
        #expect(WorkoutText.restAction(.idle) == "Empezar")
        #expect(WorkoutText.restTitle(.resting(.seconds(42))) == "0:42")
        #expect(WorkoutText.restDetail(.resting(.seconds(42))) == "de 1:30")
        #expect(WorkoutText.restAction(.resting(.seconds(42))) == "Seguir")
        #expect(WorkoutText.restTitle(.overdue(.seconds(95))) == "1:35")
        #expect(WorkoutText.restDetail(.overdue(.seconds(95))) == "A por la siguiente")
        #expect(WorkoutText.restAction(.overdue(.seconds(95))) == "Seguir")
    }
}

@Suite("Colores del entreno en curso")
struct WorkoutLookTests {
    private static let days: [RoutineTint?] = RoutineTint.allCases + [nil]

    @Test("la barra de descanso se lee entera, con relleno y sin él", arguments: Look.all)
    func restBar(look: Look) {
        for day in Self.days {
            let resting = look.restBar(day, isOverdue: false)
            let filled = resting.fill.rgb.over(resting.background, opacity: resting.fill.opacity)
            for background in [resting.background, filled] {
                #expect(resting.text.contrast(with: background) >= 4.5, "\(look.name): \(resting.text.text) sobre \(background.text)")
            }
            // Cumplido, el relleno la llena.
            let overdue = look.restBar(day, isOverdue: true)
            #expect(overdue.fill.opacity == 1)
            #expect(overdue.text.contrast(with: overdue.fill.rgb) >= 4.5)
            for action in [resting.action, overdue.action] {
                #expect(action.background.opacity == 1)
                #expect(action.text.contrast(with: action.background.rgb) >= 4.5)
            }
        }
    }

    @Test("las reps de una serie: del color del día si llega, del de quedarse corta si no", arguments: Look.all)
    func reps(look: Look) {
        #expect(look.reps(.day2, meetsTarget: true) == look.color(.day2))
        #expect(look.reps(.day2, meetsTarget: false) == look.belowTarget)
        #expect(look.reps(.day2, meetsTarget: nil) == look.text)
    }
}
