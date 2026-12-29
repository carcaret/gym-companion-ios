import Domain
import GymCoreTesting
import Testing

// Cambiar en el reloj las reps de una serie (#156).

@Suite("El dial de las reps")
struct RepsDraftTests {
    private func draft(_ reps: [Int?] = [12, 10, 9, 8], series: Int = 1) throws -> RepsDraft {
        try #require(RepsDraft(reps: reps, targetReps: 12, series: series))
    }

    @Test("empieza en la serie tocada, con sus reps")
    func start() throws {
        let draft = try draft()
        #expect(draft.series == 1)
        #expect(draft.current == 10)
        #expect(draft.applied(to: [12, 10, 9, 8]) == [12, 10, 9, 8])
    }

    @Test("una serie que no existe no se abre")
    func missingSeries() {
        #expect(RepsDraft(reps: [10, 10], targetReps: 10, series: 2) == nil)
        #expect(RepsDraft(reps: [], targetReps: 10, series: 0) == nil)
    }

    @Test("pasa de serie sin perder lo cambiado, y no se sale")
    func moves() throws {
        var draft = try draft()
        draft.set(9)
        draft.goToNext()
        draft.set(7)
        #expect(draft.applied(to: [12, 10, 9, 8]) == [12, 9, 7, 8])
        draft.goToNext()
        #expect(!draft.hasNext)
        draft.goToNext()
        #expect(draft.series == 3)
        for _ in 0..<5 { draft.goToPrevious() }
        #expect(draft.series == 0)
        #expect(!draft.hasPrevious)
        #expect(draft.hasNext)
    }

    @Test("volver al valor de antes no es un cambio")
    func undone() throws {
        var draft = try draft()
        draft.set(9)
        draft.set(10)
        #expect(draft.applied(to: [12, 10, 9, 8]) == [12, 10, 9, 8])
    }

    @Test("lo que ha cambiado el iPhone mientras se conserva, también si añade o quita series")
    func changedMeanwhile() throws {
        var draft = try draft()
        draft.set(9)
        #expect(draft.applied(to: [11, 10, 9, 8]) == [11, 9, 9, 8])
        #expect(draft.applied(to: [12, 10, 9, 8, 6]) == [12, 9, 9, 8, 6])
        #expect(draft.applied(to: [12]) == [12])
    }

    @Test("de 0, una serie fallida, a 99")
    func limits() throws {
        var draft = try draft()
        draft.set(-1)
        #expect(draft.current == 0)
        draft.set(100)
        #expect(draft.current == 99)
    }

    @Test("sin rellenar enseña el objetivo, y guardar se queda con él; las otras siguen vacías")
    func empty() throws {
        let draft = try draft([nil, nil], series: 0)
        #expect(draft.current == 12)
        #expect(draft.applied(to: [nil, nil]) == [12, nil])
    }
}

@Suite("Las reps que el iPhone aún no ha devuelto")
struct UnconfirmedRepsTests {
    private let moment = Moment(millisecondsSinceEpoch: 1_000)
    private let today = SyncFixtures.today

    @Test("espera mientras llega lo de antes; con lo suyo o con otra cosa, manda el iPhone")
    func awaiting() {
        let reps = UnconfirmedReps(base: [10, 10], reps: [10, 9], changedAt: moment)
        #expect(reps.isAwaiting(after: [10, 10]))
        #expect(!reps.isAwaiting(after: [10, 9]))
        #expect(!reps.isAwaiting(after: [8, 10]))
        #expect(!reps.isAwaiting(after: [10, 10, 10]))
    }

    @Test("con dos cambios seguidos, la respuesta al primero no pisa el segundo")
    func twoChanges() {
        var reps = UnconfirmedReps(base: [10, 10], reps: [10, 9], changedAt: moment)
        reps.change(to: [8, 9], at: moment + .seconds(5))
        #expect(reps.isAwaiting(after: [10, 9]))
        #expect(!reps.isAwaiting(after: [8, 9]))
    }

    @Test("manda todo lo cambiado, no solo lo último, y nada de lo que sigue igual")
    func change() {
        var reps = UnconfirmedReps(base: [10, 10, nil], reps: [10, 9, nil], changedAt: moment)
        #expect(reps.change(of: "press", on: today) == RepsChange(exercise: "press", day: today, reps: [1: 9], changedAt: moment))
        reps.change(to: [8, 9, nil], at: moment + .seconds(5))
        #expect(reps.change(of: "press", on: today).reps == [0: 8, 1: 9])
    }

    @Test("volver a lo de antes también se manda: el iPhone puede tener ya lo cambiado")
    func changedBack() {
        var reps = UnconfirmedReps(base: [10, 10], reps: [10, 9], changedAt: moment)
        reps.change(to: [10, 10], at: moment + .seconds(5))
        #expect(reps.change(of: "press", on: today).reps == [1: 10])
    }

    @Test("cada cambio va detrás del anterior, aunque se atrase la hora")
    func clockGoesBack() {
        var reps = UnconfirmedReps(base: [10], reps: [9], changedAt: moment)
        reps.change(to: [8], at: moment - .seconds(5))
        #expect(reps.changedAt == moment + .milliseconds(1))
    }
}

@Suite("Aplicar en el iPhone las reps cambiadas en el reloj")
struct RepsChangeTests {
    private let day = SyncFixtures.today

    private func data(_ reps: [Int?], completed: Bool = false) -> TrainingData {
        var data = TrainingData()
        data.history = [Session(date: day, routineID: "DIA1", completed: completed, logs: [
            ExerciseLog(exerciseID: "press", series: reps.count, targetReps: 10, actualReps: reps, weight: 60),
        ])]
        return data
    }

    private func change(_ reps: [Int: Int], exercise: ExerciseID = "press", day: LocalDate? = nil) -> RepsChange {
        RepsChange(exercise: exercise, day: day ?? self.day, reps: reps, changedAt: Moment(millisecondsSinceEpoch: 1))
    }

    @Test("cambia esas series y, como al teclearlas, el objetivo sigue a la mejor")
    func applies() {
        var data = data([10, 10, 8])
        data.changeReps(change([0: 12, 2: 7]))
        #expect(data.history[0].logs[0].actualReps == [12, 10, 7])
        #expect(data.history[0].logs[0].targetReps == 12)
    }

    // Puede llegar después de la petición de terminar.
    @Test("también con el entreno ya terminado, que sigue terminado")
    func completed() {
        var data = data([10, 10], completed: true)
        data.changeReps(change([1: 9]))
        #expect(data.history[0].logs[0].actualReps == [10, 9])
        #expect(data.history[0].completed)
    }

    @Test("lo que ya no está se ignora: la serie, el ejercicio o el día")
    func missing() {
        let before = data([10, 10])
        for change in [change([2: 9, -1: 9]), change([0: 9], exercise: "remo"), change([0: 9], day: day.adding(days: -1))] {
            var data = before
            data.changeReps(change)
            #expect(data == before)
        }
    }
}
