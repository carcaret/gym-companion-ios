/// Lo que se suma por días en Salud, quitando lo repetido: el iPhone y el reloj cuentan los mismos
/// pasos, y sumar las medidas de los dos los contaría dos veces.
public enum HealthDailyQuantity: Hashable, CaseIterable, Sendable {
    case steps
    /// kcal (la energía activa: incluye la de los entrenos que mide el reloj).
    case activeEnergy
}

/// El total de un día (local) que da Salud, ya sin repetidos, en la unidad de su `quantity`.
public struct HealthDailyTotal: Hashable, Sendable {
    public var date: LocalDate
    public var quantity: HealthDailyQuantity
    public var value: Double

    public init(date: LocalDate, quantity: HealthDailyQuantity, value: Double) {
        self.date = date
        self.quantity = quantity
        self.value = value
    }
}

/// Todo lo que se lee de Salud de una vez: las medidas sueltas, los totales de cada día, los tramos
/// del sueño y el perfil.
public struct HealthReading: Hashable, Sendable {
    public var samples: [HealthSample]
    public var dailyTotals: [HealthDailyTotal]
    public var sleep: [SleepInterval]
    public var profile: HealthProfile

    public init(samples: [HealthSample] = [], dailyTotals: [HealthDailyTotal] = [], sleep: [SleepInterval] = [],
                profile: HealthProfile = HealthProfile()) {
        self.samples = samples
        self.dailyTotals = dailyTotals
        self.sleep = sleep
        self.profile = profile
    }
}
