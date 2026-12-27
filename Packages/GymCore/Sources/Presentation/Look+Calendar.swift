// Los papeles de un día del Historial: en el calendario y en el círculo de cada sesión.
extension Look {
    /// Un día entrenado, relleno del color de su rutina; si ya no existe, en gris.
    public func trainedDay(_ day: RoutineTint?) -> ButtonTones {
        ButtonTones(background: Tone(day.map { color($0) } ?? secondaryText), text: ink)
    }

    /// Un día sin entreno en la rejilla del año.
    public var untrainedDay: RGB { surface2 }
}
