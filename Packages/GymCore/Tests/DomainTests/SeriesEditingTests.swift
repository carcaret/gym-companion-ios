import Domain
import Testing

@Suite("Duplicar y quitar una serie")
struct SeriesEditingTests {
    @Test("duplicar copia sus reps justo detrás")
    func duplicate() {
        var log = makeLog(series: 3, expected: 10, actual: [10, 9, 8])
        log.duplicateSeries(at: 1)
        #expect(log.series == 4)
        #expect(log.actualReps == [10, 9, 9, 8])
        #expect(log.targetReps == 10)
    }

    @Test("duplicar una serie sin reps la deja sin reps, también si la lista venía corta")
    func duplicateEmpty() {
        var log = makeLog(series: 3, expected: 10, actual: [10])
        log.duplicateSeries(at: 2)
        #expect(log.series == 4)
        #expect(log.actualReps == [10, nil, nil, nil])
    }

    @Test("quitar una serie")
    func remove() {
        var log = makeLog(series: 3, expected: 10, actual: [10, 9, 8])
        log.removeSeries(at: 1)
        #expect(log.series == 2)
        #expect(log.actualReps == [10, 8])
        #expect(log.targetReps == 10)
    }

    @Test("el objetivo sigue a la mejor serie que queda")
    func target() {
        var log = makeLog(series: 3, expected: 12, actual: [12, 10, 9])
        log.removeSeries(at: 0)
        #expect(log.targetReps == 10)
    }

    @Test("nunca queda menos de una")
    func lastOne() {
        var log = makeLog(series: 1, expected: 10, actual: [10])
        #expect(!log.canRemoveSeries)
        log.removeSeries(at: 0)
        #expect(log == makeLog(series: 1, expected: 10, actual: [10]))
        log.duplicateSeries(at: 0)
        #expect(log.canRemoveSeries)
    }

    @Test("una serie que no existe no cambia nada", arguments: [-1, 3])
    func outOfRange(index: Int) {
        let original = makeLog(series: 3, expected: 10, actual: [10, 9, 8])
        var log = original
        log.duplicateSeries(at: index)
        log.removeSeries(at: index)
        #expect(log == original)
    }
}
