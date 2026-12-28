import Domain
import Testing

// Portados de tests/unit/metrics.test.js de la PWA.

/// `makeLog` de metrics.test.js: sin `actual`, la lista vacía (no una serie sin rellenar por serie).
private func metricsLog(weight: Double = 50, series: Int = 3, expected: Int = 10, actual: [Int?] = []) -> ExerciseLog {
    makeLog(weight: weight, series: series, expected: expected, actual: actual)
}

@Suite("computeAvgReps")
struct AverageRepsTests {
    @Test("con reps reales usa el promedio de actual")
    func average() { #expect(isClose(metricsLog(actual: [10, 8, 10]).averageReps, 9.333, digits: 2)) }

    @Test("sin reps reales usa expected")
    func target() { #expect(metricsLog(expected: 12).averageReps == 12) }

    @Test("con una sola rep")
    func single() { #expect(metricsLog(actual: [8]).averageReps == 8) }
}

@Suite("computeVolume")
struct VolumeTests {
    @Test("con peso > 0: peso * series * avgReps")
    func weighted() { #expect(metricsLog(weight: 60, series: 4, actual: [10, 10, 10, 10]).volume == 60 * 4 * 10) }

    @Test("con peso = 0 (bodyweight): series * avgReps")
    func bodyweight() { #expect(metricsLog(weight: 0, series: 3, actual: [12, 12, 12]).volume == 3 * 12) }
}

@Suite("computeE1RM")
struct E1RMTests {
    @Test("peso > 0, series uniformes: max coincide con valor de cualquier serie")
    func uniform() { #expect(isClose(metricsLog(weight: 100, series: 3, actual: [6, 6, 6]).estimatedOneRepMax, 100 * (1 + 6.0 / 30), digits: 5)) }

    @Test("series con reps distintas: devuelve la de mayor reps (no el promedio)")
    func best() { #expect(isClose(metricsLog(weight: 90, series: 3, actual: [12, 11, 10]).estimatedOneRepMax, 90 * (1 + 12.0 / 30), digits: 5)) }

    @Test("ejemplo de la spec: 90kg × 12 reps → 126 kg")
    func spec() { #expect(isClose(metricsLog(weight: 90, series: 1, actual: [12]).estimatedOneRepMax, 126, digits: 1)) }

    @Test("peso = 0 (bodyweight) → retorna 0")
    func bodyweight() { #expect(metricsLog(weight: 0, series: 3, actual: [10, 10, 10]).estimatedOneRepMax == 0) }

    @Test("peso negativo → retorna 0")
    func negative() { #expect(metricsLog(weight: -10, series: 3, actual: [10, 10, 10]).estimatedOneRepMax == 0) }

    @Test("series=1, una rep")
    func oneRep() { #expect(isClose(metricsLog(weight: 80, series: 1, actual: [1]).estimatedOneRepMax, 80 * (1 + 1.0 / 30), digits: 5)) }

    @Test("reps = 0 en todas las series → excluidas → e1RM = 0")
    func zeroReps() { #expect(metricsLog(weight: 50, series: 3, expected: 0, actual: [0, 0, 0]).estimatedOneRepMax == 0) }

    @Test("reps > 30 en todas las series → excluidas → e1RM = 0")
    func tooMany() { #expect(metricsLog(weight: 50, series: 2, actual: [31, 35]).estimatedOneRepMax == 0) }

    @Test("mix de reps válidas e inválidas: solo considera las válidas")
    func mixed() { #expect(isClose(metricsLog(weight: 50, series: 3, actual: [0, 12, 35]).estimatedOneRepMax, 50 * (1 + 12.0 / 30), digits: 5)) }

    @Test("reps null en series incompletas → se ignoran")
    func nulls() { #expect(isClose(metricsLog(weight: 60, series: 3, expected: 10, actual: [12, nil, 10]).estimatedOneRepMax, 60 * (1 + 12.0 / 30), digits: 5)) }

    @Test("actual vacío → usa expected como rep única")
    func emptyActual() { #expect(isClose(metricsLog(weight: 50, expected: 10).estimatedOneRepMax, 50 * (1 + 10.0 / 30), digits: 5)) }

    @Test("expected > 30 sin actual → excluido → e1RM = 0")
    func bigTarget() { #expect(metricsLog(weight: 50, expected: 40).estimatedOneRepMax == 0) }

    @Test("reps = 30 (límite superior válido): se incluye")
    func upperBound() { #expect(isClose(metricsLog(weight: 40, series: 1, actual: [30]).estimatedOneRepMax, 80, digits: 5)) }

    @Test("reps = 1 (límite inferior válido): se incluye")
    func lowerBound() { #expect(isClose(metricsLog(weight: 100, series: 1, actual: [1]).estimatedOneRepMax, 100 * (1 + 1.0 / 30), digits: 5)) }
}

@Suite("computeAvgReps (edge cases)")
struct AverageRepsEdgeCaseTests {
    @Test("actual con nulls mezclados → suma incluye 0 por los nulls")
    func nullsAsZero() {
        // CAMBIO aprobado por el usuario (2026-10-25): la PWA contaba las series vacías como 0
        // (10, vacía, 10 → 6,67) y un entreno a medias salía con menos volumen del hecho. Ahora la
        // media es solo de las series rellenadas.
        #expect(metricsLog(weight: 50, series: 3, expected: 10, actual: [10, nil, 10]).averageReps == 10)
    }

    @Test("actual todo nulls → reduce da 0/N = 0")
    func allNull() { #expect(metricsLog(weight: 50, series: 3, expected: 10, actual: [nil, nil, nil]).averageReps == 0) }

    @Test("actual vacío [] → cae al else, retorna expected")
    func empty() { #expect(metricsLog(expected: 12).averageReps == 12) }
}

@Suite("computeVolume (edge cases)")
struct VolumeEdgeCaseTests {
    @Test("series=0 → volumen 0")
    func zeroSeries() { #expect(metricsLog(weight: 50, series: 0, expected: 10, actual: []).volume == 0) }

    @Test("reps all null (avgReps=0) → volumen 0")
    func allNull() { #expect(metricsLog(weight: 50, series: 3, expected: 10, actual: [nil, nil, nil]).volume == 0) }
}

/// `makeFullLog` de metrics.test.js.
private func fullLog(_ id: ExerciseID, weight: Double = 50, series: Int = 3, actual: [Int?] = [10, 10, 10]) -> ExerciseLog {
    makeLog(id, weight: weight, series: series, expected: 10, actual: actual)
}

private func entry(_ date: LocalDate, _ logs: [ExerciseLog]) -> Session {
    makeSession(date, completed: true, logs: logs)
}

// Los máximos de volumen y de 1RM estimado de la PWA eran para los récords: ahora los da la mejor marca
// (`personalBest`), el peso más alto y las mejores reps totales con él. Los seis tests se adaptan, sin
// quitar ninguno (aprobado por el usuario, 2026-12-27).
@Suite("getMaxMetrics")
struct MaxMetricsTests {
    // La mejor marca, en vez de los dos máximos (2026-12-27).
    @Test("devuelve máximos de volumen y e1RM para un ejercicio")
    func maxima() throws {
        let entries = [
            entry("2026-01-01", [fullLog("press", weight: 50, series: 3, actual: [10, 10, 10])]),
            entry("2026-01-02", [fullLog("press", weight: 60, series: 3, actual: [8, 8, 8])]),
        ]
        let best = try #require(entries.personalBest(of: "press"))
        #expect(best.weight == 60)
        #expect(best.totalReps == 24)
    }

    // Con la mejor marca (2026-12-27).
    @Test("ignora ejercicios que no coinciden")
    func otherExercises() {
        let entries = [entry("2026-01-01", [fullLog("press", weight: 100), fullLog("curl", weight: 20)])]
        #expect(entries.personalBest(of: "curl")?.weight == 20)
    }

    // Sin nada no hay marca, en vez de dos ceros (2026-12-27).
    @Test("historial vacío → maxVolume=0, maxE1RM=0")
    func empty() {
        #expect([Session]().personalBest(of: "press") == nil)
    }

    // Sin nada no hay marca, en vez de dos ceros (2026-12-27).
    @Test("ejercicio no encontrado → maxVolume=0, maxE1RM=0")
    func notFound() {
        #expect([entry("2026-01-01", [fullLog("press")])].personalBest(of: "sentadilla") == nil)
    }

    // Con la mejor marca (2026-12-27).
    @Test("ignora los logs saltados al calcular máximos")
    func skipped() {
        var skippedLog = fullLog("press", weight: 100, actual: [8, 8, 8])
        skippedLog.skipped = true
        let entries = [entry("2026-01-01", [skippedLog]), entry("2026-01-02", [fullLog("press", weight: 80, actual: [8, 8, 8])])]
        #expect(entries.personalBest(of: "press")?.weight == 80)
    }

    // Con el mismo peso manda la suma de reps de la sesión, no la mejor serie (2026-12-27).
    @Test("max e1RM es el de la mejor serie de la mejor sesión")
    func bestSet() {
        let entries = [
            entry("2026-01-01", [fullLog("press", weight: 90, actual: [12, 8])]),
            entry("2026-01-02", [fullLog("press", weight: 90, actual: [11, 10])]),
        ]
        #expect(entries.personalBest(of: "press")?.totalReps == 21)
    }
}

/// Portados de bar-colors.test.js (el resto de ese fichero, los colores de la tira, ya no aplica:
/// la tira cambió de diseño, decisión del usuario del 2026-12-03) y los casos de su comentario en la
/// PWA.
@Suite("computeRepShortfall")
struct RepShortfallTests {
    @Test("suma lo que faltó en cada serie rellenada")
    func sums() { #expect(makeLog(expected: 10, actual: [10, 8, 7]).repShortfall == 5) }

    @Test("las series vacías no cuentan (entreno en curso)")
    func ignoresEmpty() { #expect(makeLog(expected: 10, actual: [9, nil, nil]).repShortfall == 1) }

    @Test("superar el objetivo no compensa otra serie")
    func noCompensation() { #expect(makeLog(expected: 10, actual: [12, 8]).repShortfall == 2) }

    @Test("objetivo cumplido en todas → 0")
    func met() { #expect(makeLog(expected: 10, actual: [10, 11, 10]).repShortfall == 0) }

    @Test("todas las series clavan el objetivo → 0")
    func exact() { #expect(makeLog(expected: 10, actual: [10, 10, 10]).repShortfall == 0) }

    @Test("todas superan el objetivo → 0 (no negativo)")
    func above() { #expect(makeLog(expected: 10, actual: [12, 11, 13]).repShortfall == 0) }

    @Test("una serie corta → déficit de esa serie")
    func oneShort() { #expect(makeLog(expected: 10, actual: [10, 10, 9]).repShortfall == 1) }

    @Test("mismo total de reps → mismo shortfall (independiente del orden)")
    func order() {
        let a = makeLog(expected: 10, actual: [10, 10, 9]).repShortfall
        let b = makeLog(expected: 10, actual: [10, 9, 10]).repShortfall
        #expect(a == b)
        #expect(a == 1)
    }

    @Test("varias cortas → suma de faltantes")
    func several() {
        #expect(makeLog(expected: 10, actual: [10, 10, 8]).repShortfall == 2)
        #expect(makeLog(expected: 10, actual: [9, 8, 8]).repShortfall == 5)
    }

    @Test("mezcla superadas y cortas → solo cuentan las cortas")
    func mixed() { #expect(makeLog(expected: 10, actual: [12, 8, 10]).repShortfall == 2) }

    @Test("series sin rellenar (null) se ignoran — entreno en curso")
    func empty() {
        #expect(makeLog(expected: 10, actual: [10, 9, nil]).repShortfall == 1)
        #expect(makeLog(expected: 10, actual: [nil, nil, nil]).repShortfall == 0)
    }

    @Test("actual vacío → 0")
    func noActual() { #expect(makeLog(expected: 10, actual: []).repShortfall == 0) }
}

@Suite("Sesión completa")
struct CompleteLogTests {
    @Test("todas las series apuntadas → completa")
    func complete() { #expect(makeLog(series: 3, expected: 10, actual: [10, 8, 7]).isComplete) }

    @Test("una serie vacía o que falta → no completa")
    func incomplete() {
        #expect(!makeLog(series: 3, expected: 10, actual: [10, nil, 7]).isComplete)
        #expect(!makeLog(series: 3, expected: 10, actual: [10, 8]).isComplete)
    }

    @Test("sin series → no completa")
    func noSeries() { #expect(!makeLog(series: 0, expected: 10, actual: []).isComplete) }
}
