import Domain
import Presentation
import Testing

@Suite("Textos del reloj")
struct WatchTextTests {
    @Test("el peso en kilos con coma decimal")
    func weight() {
        #expect(WatchText.weight(62.5) == "62,5 kg")
        #expect(WatchText.weight(80) == "80 kg")
    }

    @Test("sin peso, peso corporal")
    func bodyweight() {
        #expect(WatchText.weight(0) == "Peso corporal")
    }

    @Test("junto al peso, las reps de la mejor si es del peso de hoy; si no, las objetivo")
    func planReps() {
        func exercise(weight: Double, best: WatchSnapshot.Reference?) -> WatchSnapshot.Exercise {
            WatchSnapshot.Exercise(name: "Press", weight: weight, series: 4, targetReps: 11, skipped: false, best: best, last: nil)
        }
        let best = WatchSnapshot.Reference(date: LocalDate(iso: "2026-09-25")!, weight: 32.5, reps: [11, 11, 10, 8])
        #expect(WatchText.planReps(exercise(weight: 32.5, best: best)) == "11·11·10·8")
        #expect(WatchText.planReps(exercise(weight: 35, best: best)) == "11·11·11·11", "Peso subido: las objetivo")
        #expect(WatchText.planReps(exercise(weight: 35, best: nil)) == "11·11·11·11", "Nunca hecho: las objetivo")
    }

    @Test("una casilla por serie, con las mismas reps que van junto al peso; sin rellenar, una raya")
    func seriesReps() {
        func exercise(weight: Double) -> WatchSnapshot.Exercise {
            let best = WatchSnapshot.Reference(date: LocalDate(iso: "2026-09-25")!, weight: 32.5, reps: [11, nil, 8])
            return WatchSnapshot.Exercise(name: "Press", weight: weight, series: 4, targetReps: 11, skipped: false, best: best, last: nil)
        }
        #expect(WatchText.seriesReps(exercise(weight: 32.5)) == ["11", "—", "8"])
        #expect(WatchText.seriesReps(exercise(weight: 35)) == ["11", "11", "11", "11"], "Peso subido: las objetivo")
    }

    @Test("cuándo se hizo una rutina, en días: hoy, ayer, hace N días o nunca")
    func lastDone() {
        let today = LocalDate(iso: "2026-12-27")!
        func text(_ days: Int) -> String { WatchText.lastDone(today.adding(days: -days), today: today) }
        #expect(text(0) == "Hoy")
        #expect(text(1) == "Ayer")
        #expect(text(2) == "Hace 2 días")
        #expect(text(7) == "Hace 7 días", "En días, no «Hace 1 semana»")
        #expect(text(45) == "Hace 45 días", "También pasado un mes")
        #expect(text(-1) == "Hoy", "El reloj aún va por el día anterior")
        #expect(WatchText.lastDone(nil, today: today) == "Nunca hecha")
    }

    @Test("la rutina que toca, con cuántos ejercicios tiene")
    func due() {
        #expect(WatchText.due(exercises: 7) == "Te toca · 7 ejercicios")
    }

    @Test("lo que dice VoiceOver: la posición y las reps, como se hablan")
    func spoken() {
        #expect(WatchText.spokenPosition(2, of: 7) == "Ejercicio 3 de 7")
        #expect(WatchText.spokenReps([10, 10, 8]) == "10, 10 y 8 repeticiones")
        #expect(WatchText.spokenReps([10, nil, 8]) == "10, sin rellenar y 8 repeticiones")
        #expect(WatchText.spokenReps([8]) == "8 repeticiones")
        #expect(WatchText.spokenReps([1]) == "1 repetición")
    }

    @Test("qué hace tocar el tiempo en cada momento, para VoiceOver")
    func restHint() {
        #expect(WatchText.restHint(.idle) == "Empieza el descanso")
        #expect(WatchText.restHint(.resting(.seconds(30))) == "Termina el descanso")
        #expect(WatchText.restHint(.overdue(.seconds(95))) == "Termina el descanso")
    }

    @Test("la posición del ejercicio en la rutina")
    func position() {
        #expect(WatchText.position(1, of: 6) == "2/6")
    }

    @Test("el tiempo en minutos y segundos, también pasada la hora")
    func duration() {
        #expect(WatchText.duration(.zero) == "0:00")
        #expect(WatchText.duration(.seconds(65)) == "1:05")
        #expect(WatchText.duration(.seconds(1421)) == "23:41")
        #expect(WatchText.duration(.seconds(3733)) == "62:13")
        #expect(WatchText.duration(.seconds(6203)) == "103:23")
        #expect(WatchText.duration(.milliseconds(59_900)) == "0:59")
    }

    @Test("lo que dice el descanso en cada momento")
    func restLabel() {
        #expect(WatchText.restLabel(.idle) == "toca para descansar")
        #expect(WatchText.restLabel(.resting(.seconds(30))) == "Descanso")
        #expect(WatchText.restLabel(.overdue(.seconds(95))) == "A por la siguiente")
    }

    @Test("el pulso redondeado, o una raya sin medida")
    func heartRate() {
        #expect(WatchText.heartRate(127.6) == "128")
        #expect(WatchText.heartRate(nil) == "—")
    }

    @Test("lo medido en el entreno terminado; sin pulso, solo las kcal")
    func measured() {
        func summary(heartRate: Double?) -> WorkoutSummary {
            WorkoutSummary(duration: .seconds(3000), activeEnergy: 411.6, averageHeartRate: heartRate)
        }
        #expect(WatchText.measured(summary(heartRate: 118.2)) == "412 kcal · 118 ppm")
        #expect(WatchText.measured(summary(heartRate: nil)) == "412 kcal")
    }

    @Test("las kcal redondeadas")
    func energy() {
        #expect(WatchText.energy(171.5) == "172")
    }

    @Test("cuántos ejercicios tiene el entreno")
    func exerciseCount() {
        #expect(WatchText.exerciseCount(7) == "7 ejercicios")
        #expect(WatchText.exerciseCount(1) == "1 ejercicio")
    }
}
