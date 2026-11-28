import Domain

/// Por qué no se pudo leer Salud.
public enum HealthReadError: Error, Hashable, Sendable {
    /// El aparato no tiene Salud (un iPad, el simulador sin datos...).
    case unavailable
    /// Salud ha dado un error al pedir permiso o al leer.
    case failed
}

/// Puerto: lo que hay en Salud para el `salud.json`, de una vez (`HealthReading`): las medidas
/// sueltas (`HealthQuantity`) en su unidad, los totales de cada día ya sin lo repetido entre el
/// iPhone y el reloj, los tramos del sueño y el perfil. Lo que sigue el día a día (`isTracking`, los
/// totales y el sueño), desde `trackingStart` (lo de antes no se guarda: no hace falta leerlo); lo
/// demás, todo.
///
/// La primera vez pide permiso para leerlo (con la app delante). Sin permiso, iOS no da error en las
/// medidas: Salud parece vacío. El perfil sin permiso o sin poner sale sin ese dato, sin hacer fallar
/// lo demás.
public protocol HealthSampleSource: Sendable {
    func read(trackingSince trackingStart: LocalDate) async throws(HealthReadError) -> HealthReading
}
