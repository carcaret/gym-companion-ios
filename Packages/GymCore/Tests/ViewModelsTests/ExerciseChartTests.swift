import Domain
import GymCoreTesting
import Presentation
import Testing
import ViewModels

private let day = SyncFixtures.day

// tests/e2e/charts-full.spec.js. La pestaña Gráficas dejó de existir: la gráfica de cada ejercicio está
// en su ficha (decisión del usuario, 2026-12-27, #138). Los que probaban el rango de fechas y el
// buscador, en docs/pwa-tests-no-aplican.tsv.
@MainActor
@Suite("Graficas completo")
struct ChartsFullTests {
    private func model(_ exercise: ExerciseID) async -> ExerciseModel {
        let base = await AppHarness.start(local: PWATestDB.data)
        return ExerciseModel(exercise: exercise, from: nil, app: base.app, clock: base.clock)
    }

    // Las dos gráficas (e1RM y peso) son ahora una, con selector.
    @Test("seleccionar ejercicio muestra 2 canvas")
    func twoCharts() async throws {
        let model = await model("press_banca")
        for measure in [ExerciseMeasure.e1RM, .weight] {
            model.choose(.measure(measure))
            let chart = try #require(model.chart)
            #expect(chart.measure == measure)
            #expect(!chart.points.isEmpty)
        }
    }

    @Test("cambiar ejercicio actualiza graficas")
    func changeExercise() async throws {
        let models = [await model("press_banca"), await model("sentadilla")]
        for model in models { model.choose(.measure(.weight)) }
        let first = try #require(models[0].chart)
        let second = try #require(models[1].chart)
        #expect(first != second)
    }

    // Sin leyenda: el nombre de cada medida, en su botón.
    @Test("leyenda de gráficas no contiene nombre de ejercicio")
    func legend() async {
        let model = await model("press_banca")
        let labels = model.tabs.map(ExerciseText.tab)
        #expect(labels.allSatisfy { !$0.contains(model.name) })
        #expect(labels.contains("e1RM"))
    }
}

@Suite("Eje de las gráficas")
struct ChartValueRangeTests {
    private func chart(_ values: [Double]) -> ExerciseChart {
        let points = values.enumerated().map { ChartPoint(date: day("2026-10-0\($0.offset + 1)"), value: $0.element) }
        return ExerciseChart(measure: .e1RM, points: points, today: SyncFixtures.today)
    }

    @Test("se ajusta a los valores con un 10 % de margen, sin empezar en 0")
    func fitsTheValues() {
        #expect(chart([70, 85, 90]).valueRange == 68...92)
    }

    @Test("nunca baja de 0")
    func neverBelowZero() {
        #expect(chart([0, 50]).valueRange.lowerBound == 0)
    }

    @Test("con un solo valor deja margen a los dos lados")
    func singleValue() {
        #expect(chart([60]).valueRange == 54...66)
        #expect(chart([0.5]).valueRange == 0...1.5)
    }

    @Test("sin puntos, un eje cualquiera")
    func empty() {
        #expect(chart([]).valueRange == 0...1)
    }

    @Test("las fechas van de la primera sesión a la última; con una sola, en el medio")
    func dates() {
        #expect(chart([70, 85, 90]).dateRange == day("2026-10-01")...day("2026-10-03"))
        #expect(chart([70]).dateRange == day("2026-09-30")...day("2026-10-02"))
        #expect(chart([70]).marks == [DateAxis.Mark(date: day("2026-10-01"), label: "1 oct")])
    }

    @Test("la fecha resaltada quita las del eje que pisaría")
    func coveredMarks() {
        let points = [day("2026-08-20"), day("2026-10-20")].map { ChartPoint(date: $0, value: 50) }
        let chart = ExerciseChart(measure: .weight, points: points, today: SyncFixtures.today)
        func covered(by date: String) -> [String] { chart.marks.filter { chart.isCovered($0, by: day(date)) }.map(\.label) }
        #expect(chart.marks.map(\.label) == ["sept", "oct"])
        #expect(covered(by: "2026-10-05") == ["oct"])
        #expect(covered(by: "2026-10-20").isEmpty)
        #expect(chart.markedDay(day("2026-10-20")) == "20/10")
    }

    @Test("con muchas sesiones, los puntos se tocarían: solo la línea")
    func manyPoints() {
        func chart(_ count: Int) -> ExerciseChart {
            ExerciseChart(measure: .weight, points: (0..<count).map { ChartPoint(date: day("2024-01-01").adding(days: $0 * 4), value: 50) },
                          today: SyncFixtures.today)
        }
        #expect(chart(40).showsEveryPoint)
        #expect(!chart(41).showsEveryPoint)
    }
}
