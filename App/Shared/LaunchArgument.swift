/// Los argumentos de arranque de las capturas y los tests de interfaz. Los comparten la app del
/// iPhone, la del reloj y sus tests de interfaz (`project.yml`), para que nadie escriba el texto a
/// mano.
enum LaunchArgument: String {
    /// Datos de ejemplo en una carpeta temporal y sin GitHub (`DemoData`).
    case demo = "-demo"
    /// El reloj, sin entreno en curso.
    case demoWithoutWorkout = "-demo-sin-entreno"
    /// El reloj, con `demo`: descansando desde hace los segundos que van detrás, con el tiempo parado.
    case watchRest = "-descanso"
    /// El reloj, con `demo`: como con la muñeca bajada, que el simulador no sabe hacer.
    case watchWristDown = "-muneca-bajada"
    /// El reloj, con `demo`: con letra grande.
    case watchLargeText = "-letra-grande"
    /// Con `demo`, el fichero de los datos estropeado (la pantalla de error).
    case unreadableData = "-datos-ilegibles"
    /// Con `demo`, el Día 1 con diez ejercicios más: no cabe en la pantalla ni con las tarjetas
    /// encogidas (ordenar desplazando).
    case longWorkout = "-entreno-largo"
    /// Avisos de 10 s: XCUITest espera a que la app se quede quieta, y tras una animación larga
    /// (tirar para sincronizar) el aviso de 2,5 s ya se había ido.
    case longNotices = "-avisos-largos"
    /// Bocadillos de las gráficas de 10 s: lo mismo que los avisos. Con la máquina del CI cargada,
    /// entre el toque y la captura pasaban 4 s y el de 3 s ya se había ido (2026-12-03).
    case longBubbles = "-bocadillos-largos"
    /// Con `demo`, el aspecto que va detrás (`Look`), para capturar el otro sin recompilar.
    case look = "-aspecto"
    /// Con `demo`, la pantalla de muestra de las piezas del rediseño en vez de la app.
    case components = "-piezas"
    /// Con `demo`, la pantalla de muestra de la actividad en vivo en vez de la app.
    case liveActivity = "-actividad"
    /// Con `demo`, la pantalla que va detrás, sin recorrer la app hasta ella. Los nombres los pone cada
    /// pantalla en su fichero de `Shared/Screens`.
    case screen = "-pantalla"
    /// Con `screen`, la pestaña en la que se abre una pantalla compartida (`AppRoute`): `routines`,
    /// `history` o `progress`. Sin él, la primera.
    case tab = "-pestana"

    /// Los valores de `look`, con los nombres de los aspectos.
    enum Look: String {
        case sobrio, colorDelDia
    }

    func isPresent(in arguments: [String]) -> Bool {
        arguments.contains(rawValue)
    }

    /// Lo que va detrás del argumento, si está.
    func value(in arguments: [String]) -> String? {
        arguments.firstIndex(of: rawValue).flatMap { arguments.dropFirst($0 + 1).first }
    }
}
