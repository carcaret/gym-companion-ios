import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

/// La ficha de un ejercicio (#133, lo que comparten sus entradas; la pantalla es de #138).
@MainActor
@Suite("Ficha de un ejercicio")
struct ExerciseModelTests {
    private func model(_ exercise: ExerciseID, from routine: RoutineID? = nil, _ data: TrainingData = PWATestDB.data,
                       openSession: @escaping @MainActor (LocalDate) -> Void = { _ in }) async -> ExerciseModel {
        let base = await AppHarness.start(local: data)
        return ExerciseModel(exercise: exercise, from: routine, app: base.app, clock: base.clock, openSession: openSession)
    }

    @Test("el nombre y el grupo del ejercicio")
    func header() async {
        let model = await model("press_banca")
        #expect(model.name == "Press Banca")
        #expect(model.group == .pecho)
        #expect(model.groupName == "Pecho")
    }

    @Test("el color es el del día desde el que se abre")
    func day() async {
        #expect(await model("press_banca", from: "DIA3").day == .day3)
        #expect(await model("press_banca").day == .day1)
    }

    @Test("las gráficas llevan toda la historia, sin elegir fechas")
    func wholeHistory() async {
        let charts = await model("press_banca").charts
        #expect(charts.map(\.label) == ["e1RM", "Peso"])
        #expect(charts.last?.points.map(\.value) == [50, 60])
    }

    @Test("sin historial no hay gráficas")
    func withoutHistory() async {
        #expect(await model("ejercicio_sin_historial").charts.isEmpty)
    }

    @Test("tocar una sesión la abre en el Historial")
    func session() async {
        var opened: [LocalDate] = []
        await model("press_banca", openSession: { opened.append($0) }).openSession(SyncFixtures.day("2024-01-08"))
        #expect(opened == [SyncFixtures.day("2024-01-08")])
    }
}
