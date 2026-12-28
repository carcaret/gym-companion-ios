import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

@MainActor
@Suite("Todos los ejercicios")
struct AllExercisesModelTests {
    /// Sin el Día 1, el Curl Bíceps ya no está en ninguna rutina.
    private static var withoutDay1: TrainingData {
        var data = PWATestDB.data
        data.routines.removeAll { $0.id == "DIA1" }
        return data
    }

    private static func day(_ iso: String) -> LocalDate { LocalDate(iso: iso)! }

    private func model(_ data: TrainingData = PWATestDB.data) async -> AllExercisesModel {
        AllExercisesModel(app: await AppHarness.start(local: data).app)
    }

    @Test("los que tienen historial, por nombre, con el color de su primera rutina")
    func rows() async {
        let rows = await model().rows
        #expect(rows.map(\.name) == ["Curl Bíceps", "Press Banca", "Sentadilla"])
        #expect(rows.map(\.day) == [.day1, .day1, .day2])
        #expect(rows.first?.group == .biceps)
    }

    @Test("cada uno, con el peso y las reps de su última vez, y al tocarlo se abre su ficha")
    func lastSession() async throws {
        let row = try #require(await model().rows.first { $0.exerciseID == "press_banca" })
        #expect(row.weight == "60 kg")
        #expect(row.reps == "10·10·8")
        #expect(row.lastTime == nil)
        #expect(row.spoken == "Press Banca, 60 kilos, 10, 10, 8")
        #expect(row.route == .exercise("press_banca", from: nil))
    }

    @Test("lo saltado y lo que está sin terminar no es la última vez")
    func onlyDone() async throws {
        var data = PWATestDB.data
        var skipped = ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [], weight: 70)
        skipped.skipped = true
        data.history.append(Session(date: Self.day("2024-01-15"), routineID: "DIA1", completed: true, logs: [skipped]))
        data.history.append(Session(date: Self.day("2024-01-16"), routineID: "DIA1", completed: false, logs: [
            ExerciseLog(exerciseID: "press_banca", series: 3, targetReps: 10, actualReps: [10], weight: 80),
        ]))
        let row = try #require(await model(data).rows.first { $0.exerciseID == "press_banca" })
        #expect(row.weight == "60 kg")
    }

    @Test("un filtro por rutina, con su color, y los antiguos al final; ninguno puesto")
    func filters() async {
        let filters = await model().filters
        #expect(filters.map(\.title) == ["Día 1", "Día 2", "Día 3", "Antiguos"])
        #expect(filters.map(\.day) == [.day1, .day2, .day3, nil])
        #expect(filters.allSatisfy { !$0.isSelected })
    }

    @Test("el filtro de una rutina enseña los suyos, en su orden y con su color, y la ficha se abre desde ella")
    func routineFilter() async {
        let model = await model()
        model.toggle(.routine("DIA1"))
        #expect(model.rows.map(\.name) == ["Press Banca", "Curl Bíceps"])
        #expect(model.filters.map(\.isSelected) == [true, false, false, false])

        model.toggle(.routine("DIA3"))
        #expect(model.rows.map(\.name) == ["Press Banca", "Sentadilla"])
        #expect(model.rows.map(\.day) == [.day3, .day3])
        #expect(model.rows.first?.route == .exercise("press_banca", from: "DIA3"))
        #expect(model.countText == "2 ejercicios")
    }

    @Test("tocar otra vez el filtro lo quita")
    func toggleOff() async {
        let model = await model()
        model.toggle(.former)
        model.toggle(.former)
        #expect(model.filter == nil)
        #expect(model.rows.count == 3)
    }

    @Test("los antiguos, el más reciente primero, con la fecha de su última vez y sin color")
    func formerFilter() async {
        var data = Self.withoutDay1
        data.routines.removeAll { $0.id == "DIA3" }  // Press Banca y Curl Bíceps, del 8 de enero
        data.catalog = Catalog(data.catalog.all + [Exercise(id: "remo", name: "Remo", group: .espalda)])
        data.history.append(Session(date: Self.day("2024-01-09"), routineID: "DIA3", completed: true, logs: [
            ExerciseLog(exerciseID: "remo", series: 1, targetReps: 10, actualReps: [9], weight: 0),
        ]))
        let model = await model(data)
        model.toggle(.former)
        #expect(model.rows.map(\.name) == ["Remo", "Curl Bíceps", "Press Banca"])
        #expect(model.rows.map(\.lastTime) == ["Última vez, 9 ene 2024", "Última vez, 8 ene 2024", "Última vez, 8 ene 2024"])
        #expect(model.rows.allSatisfy { $0.day == nil })
        #expect(model.rows.first?.weight == nil)
        #expect(model.rows.first?.spoken == "Remo, 9, Última vez, 9 ene 2024")
    }

    @Test("sin filtro, uno antiguo también sale, con su fecha y sin color")
    func formerAmongAll() async {
        let rows = await model(Self.withoutDay1).rows
        #expect(rows.map(\.name) == ["Curl Bíceps", "Press Banca", "Sentadilla"])
        #expect(rows.first?.day == nil)
        #expect(rows.map(\.lastTime) == ["Última vez, 8 ene 2024", nil, nil])
    }

    @Test("se busca sin tildes ni mayúsculas, dentro del filtro")
    func search() async {
        let model = await model()
        model.query = " BICEPS "
        #expect(model.rows.map(\.name) == ["Curl Bíceps"])
        #expect(model.countText == "1 ejercicio")
        model.toggle(.routine("DIA2"))
        #expect(model.rows.isEmpty)
        #expect(model.emptyReason == .noMatches)
    }

    @Test("sin filas, por qué")
    func empty() async {
        let model = await model()
        #expect(model.emptyReason == nil)
        model.toggle(.former)
        #expect(model.emptyReason == .noFormer)
        #expect(await self.model(TrainingData()).emptyReason == .noHistory)

        var data = PWATestDB.data
        data.history.removeAll { $0.routineID == "DIA2" }
        let withoutDay2 = await self.model(data)
        withoutDay2.toggle(.routine("DIA2"))
        #expect(withoutDay2.emptyReason == .noHistory)
    }
}
