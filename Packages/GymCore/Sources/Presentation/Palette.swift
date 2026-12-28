/// Los colores que no dependen del aspecto (`Look`): los que dicen algo (bien, pendiente, error) y los
/// fondos de las acciones de deslizar. Aquí para que sus tests comprueben el contraste.
public enum Palette {
    public static let white = RGB(hex: 0xFFFFFF)

    // Un color, un significado (repaso de la HIG, 2026-10-28).
    public static let success = RGB(hex: 0x5DCAA5)
    public static let warning = RGB(hex: 0xDCDCAA)
    public static let error = RGB(hex: 0xE2706A)
    public static let statuses = [success, warning, error]

    // Fondos de las acciones de deslizar, con el texto blanco de iOS encima: los colores de la PWA
    // (azul 2,9:1 y rojo 3,6:1) no llegaban.
    public static let actionBlue = RGB(hex: 0x3A78AD)
    public static let actionRed = RGB(hex: 0xC93434)
    public static let actionGray = RGB(hex: 0x5A5A5F)
    public static let actions = [actionBlue, actionRed, actionGray]
}
