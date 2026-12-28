import Domain
import Presentation
import Testing

@Suite("Eje de las fechas")
struct DateAxisTests {
    private func labels(_ from: LocalDate, _ to: LocalDate, today: LocalDate = "2026-12-28") -> [String] {
        DateAxis.marks(from: from, to: to, today: today).map(\.label)
    }

    @Test("en unos meses, cada uno en su día 1")
    func months() {
        #expect(DateAxis.marks(from: "2026-09-24", to: "2026-12-21", today: "2026-12-28") == [
            DateAxis.Mark(date: "2026-10-01", label: "oct"), DateAxis.Mark(date: "2026-11-01", label: "nov"),
            DateAxis.Mark(date: "2026-12-01", label: "dic"),
        ])
        #expect(labels("2026-10-01", "2026-12-01") == ["oct", "nov", "dic"])
    }

    @Test("en más tiempo, los meses que quepan, y enero dice el año")
    func manyMonths() {
        #expect(labels("2026-02-10", "2026-12-21") == ["mar", "may", "jul", "sept", "nov"])
        #expect(labels("2025-11-20", "2026-04-03") == ["dic", "2026", "feb", "mar", "abr"])
        #expect(labels("2025-06-10", "2026-12-21") == ["jul", "2026", "jul"])
    }

    @Test("en varios años, solo los años")
    func years() {
        #expect(labels("2022-05-10", "2026-12-21") == ["2023", "2024", "2025", "2026"])
        #expect(labels("2014-05-10", "2026-12-21") == ["2015", "2020", "2025"])
    }

    @Test("nunca más de cinco marcas, ni menos de dos si hay dos meses")
    func count() {
        let first: LocalDate = "2020-01-15"
        for days in stride(from: 62, through: 9000, by: 7) {
            let marks = DateAxis.marks(from: first, to: first.adding(days: days), today: "2026-12-28")
            #expect((2...5).contains(marks.count), "\(days) días")
            #expect(marks.allSatisfy { $0.date >= first && $0.date <= first.adding(days: days) })
        }
    }

    @Test("todo en un año que no es este: el primero lo dice")
    func anotherYear() {
        #expect(labels("2024-03-10", "2024-06-20") == ["abr 2024", "may", "jun"])
    }

    @Test("en pocas semanas, el primer día y el último")
    func days() {
        #expect(labels("2026-12-01", "2026-12-21") == ["1 dic", "21 dic"])
        #expect(labels("2026-12-21", "2026-12-21") == ["21 dic"])
    }
}

@Suite("Textos de la ficha de un ejercicio")
struct ExerciseTextTests {
    private let log = ExerciseLog(exerciseID: "press", series: 3, targetReps: 10, actualReps: [10, 10, 8], weight: 52.5)
    private let bodyweight = ExerciseLog(exerciseID: "dominadas", series: 2, targetReps: 10, actualReps: [10, 8], weight: 0)

    @Test("las medidas, cortas en el botón y enteras para VoiceOver")
    func measures() {
        #expect(ExerciseMeasure.allCases.map(ExerciseText.measure) == ["Peso", "Reps totales", "e1RM"])
        #expect(ExerciseMeasure.allCases.map(ExerciseText.spokenMeasure) == ["Peso", "Repeticiones totales", "Máximo estimado a una repetición"])
    }

    @Test("el día, con el año si no es el de hoy")
    func day() {
        #expect(ExerciseText.day("2026-09-06", today: "2026-12-28") == "6 sept")
        #expect(ExerciseText.day("2025-09-06", today: "2026-12-28") == "6 sept 2025")
    }

    @Test("el bocadillo de un punto dice su sesión y, si no está ya en ella, el valor de la medida")
    func bubble() {
        // Los kilos, con coma decimal y la unidad, como en el resto de la app (2026-10-27). La sesión
        // entera y no solo el valor, desde la ficha (#138).
        #expect(LogText.summary(log) == "52,5 kg · 10·10·8")
        #expect(ExerciseText.bubbleDetail(.weight, value: 52.5, day: "21 dic") == "21 dic")
        #expect(ExerciseText.bubbleDetail(.totalReps, value: 28, day: "21 dic") == "21 dic · 28 reps")
        #expect(ExerciseText.bubbleDetail(.e1RM, value: 70.2, day: "21 dic") == "21 dic · e1RM: 70,2 kg")
    }

    @Test("la gráfica en una frase, de principio a fin")
    func chart() {
        #expect(ExerciseText.chart(.weight, from: 50, on: "8 ene 2024", to: 60, on: "21 dic")
            == "Gráfica de peso: de 50 kg el 8 ene 2024 a 60 kg el 21 dic")
        #expect(ExerciseText.chart(.totalReps, only: 1, on: "21 dic") == "Gráfica de repeticiones totales: 1 rep el 21 dic")
        #expect(ExerciseText.chart(.e1RM, only: 70.2, on: "21 dic") == "Gráfica de máximo estimado a una repetición: 70,2 kg el 21 dic")
    }

    @Test("una sesión, para VoiceOver")
    func session() {
        #expect(ExerciseText.spokenSession(log, day: "21 dic", record: .weight) == "21 dic, 52,5 kg, 10, 10, 8 repeticiones, récord de peso")
        #expect(ExerciseText.spokenSession(bodyweight, day: "21 dic", record: nil) == "21 dic, 10, 8 repeticiones")
        let empty = ExerciseLog(exerciseID: "press", series: 2, targetReps: 10, actualReps: [nil, nil], weight: 50)
        #expect(ExerciseText.spokenSession(empty, day: "21 dic", record: nil) == "21 dic, 50 kg, sin repeticiones apuntadas")
        let half = ExerciseLog(exerciseID: "press", series: 2, targetReps: 10, actualReps: [10], weight: 50)
        #expect(ExerciseText.spokenSession(half, day: "21 dic", record: .reps) == "21 dic, 50 kg, 10 repeticiones, récord de repeticiones")
    }

    @Test("la mejor marca; sin peso, solo las reps")
    func best() {
        #expect(ExerciseText.bestRepsLabel(log) == "reps con ese peso (10·10·8)")
        #expect(ExerciseText.bestRepsLabel(bodyweight) == "reps en tu mejor sesión (10·8)")
    }
}

@Suite("Textos de «Últimas» en la ficha")
struct RecentTabTextTests {
    @Test("lo que falta en el plan, y en pasado en otra sesión")
    func missing() {
        #expect([0, 1, 3, nil].map { ExerciseText.plan(repsToTarget: $0) }
            == ["Toca subir", "Te falta 1 rep", "Te faltan 3 reps", "Con series sin apuntar"])
        #expect([0, 1, 7, nil].map { ExerciseText.past(repsToTarget: $0) }
            == ["Objetivo cumplido", "Faltó 1 rep", "Faltaron 7 reps", "Con series sin apuntar"])
    }

    @Test("de qué sesión sale el plan, y si el objetivo ha subido desde entonces")
    func origin() {
        #expect(ExerciseText.planOrigin(day: "21 dic", isLatest: true, raisedTarget: nil) == "Tu última vez, el 21 dic.")
        #expect(ExerciseText.planOrigin(day: "9 dic", isLatest: false, raisedTarget: 10)
            == "El plan sale de tu mejor sesión reciente, el 9 dic. Desde entonces vas a por 10.")
        #expect(ExerciseText.otherSession(day: "26 dic", isLatest: true) == "Tu última vez, el 26 dic.")
        #expect(ExerciseText.otherSession(day: "4 dic", isLatest: false) == "Sesión del 4 dic.")
    }

    @Test("cada serie frente al objetivo")
    func series() {
        #expect([9, 10, 8, 6, nil].map { ExerciseText.seriesResult($0, target: 9) } == ["cumple", "cumple", "falta 1", "faltan 3", ""])
    }

    @Test("el peso, si lo hay, y el objetivo")
    func load() {
        #expect(ExerciseText.load(ExerciseLog(exerciseID: "press", series: 1, targetReps: 9, actualReps: [9], weight: 32)) == "32 kg · objetivo 9")
        #expect(ExerciseText.load(ExerciseLog(exerciseID: "press", series: 1, targetReps: 9, actualReps: [9], weight: 0)) == "objetivo 9")
    }
}
