import Domain
import GymCoreTesting
import Testing
import ViewModels

// Navegación de la PWA (`navigateToTab` de app.js), con las pestañas de iOS.
@MainActor
@Suite("Navegación")
struct NavigationModelTests {
    @Test("arranca en Entrenar")
    func startsOnRoutines() {
        #expect(NavigationModel().selectedTab == .routines)
    }

    // Sin pestaña Ajustes: la configuración de GitHub se abre desde el indicador de la
    // sincronización (decisión del usuario, 2026-10-26).
    // Gráficas dejó de ser una pestaña: es la ficha de cada ejercicio (decisión del usuario,
    // 2026-12-27, #133).
    @Test("las pestañas son Entrenar, Historial y Progreso, en ese orden")
    func tabs() {
        #expect(AppTab.allCases == [.routines, .history, .progress])
    }

    @Test("tocar una pestaña la selecciona")
    func select() {
        let navigation = NavigationModel()
        navigation.select(.history)
        #expect(navigation.selectedTab == .history)
    }

    // Un ejercicio desde Progreso no salta de pestaña ni tiene botón de volver propio: su ficha entra
    // empujada dentro de Progreso (`AppRoute.exercise`), con la vuelta de iOS (decisión del usuario,
    // 2026-10-25).

    // Como en iOS: cambiar de pestaña conserva la pantalla de cada una; tocar otra vez la pestaña
    // activa vuelve a su pantalla de entrada. La PWA volvía a la entrada al cambiar de pestaña
    // (decisión del usuario, 2026-10-25).
    @Test("tocar otra vez la pestaña activa la vuelve a seleccionar, sin cambiar de pestaña")
    func reselect() {
        let navigation = NavigationModel()
        navigation.select(.history)
        #expect(navigation.reselection == nil)
        navigation.select(.history)
        #expect(navigation.selectedTab == .history)
        #expect(navigation.reselection?.tab == .history)
    }

    @Test("tocarla dos veces seguidas cuenta dos veces")
    func reselectTwice() {
        let navigation = NavigationModel()
        navigation.select(.routines)
        let first = navigation.reselection
        navigation.select(.routines)
        #expect(navigation.reselection != first)
        #expect(navigation.reselection?.tab == .routines)
    }

    @Test("cambiar a otra pestaña no cuenta como volver a tocarla")
    func switchIsNotReselect() {
        let navigation = NavigationModel()
        navigation.select(.history)
        navigation.select(.routines)
        #expect(navigation.reselection == nil)
    }

    /// Al volver a abrir la app después de que iOS la cerrase, la pestaña de antes (repaso de la
    /// HIG, 2026-10-28). Se guarda por su nombre; uno que ya no exista no cambia nada.
    @Test("vuelve a la pestaña guardada sin contar como volver a tocarla")
    func restore() {
        let model = NavigationModel()
        model.restore(AppTab.history.rawValue)
        #expect(model.selectedTab == .history)
        #expect(model.reselection == nil)
        model.restore("otra")
        #expect(model.selectedTab == .history)
        model.restore(nil)
        #expect(model.selectedTab == .history)
    }

    @Test("si la pestaña guardada era Gráficas, abre Progreso, donde están ahora")
    func restoreCharts() {
        let model = NavigationModel()
        model.restore("charts")
        #expect(model.selectedTab == .progress)
    }

    @Test("abrir una pantalla la empuja en la pestaña visible, y cada pestaña guarda lo suyo")
    func open() {
        let model = NavigationModel()
        model.open(.exercise("press", from: "DIA1"))
        model.select(.progress)
        model.open(.allExercises)
        model.open(.exercise("curl", from: nil))
        #expect(model.path(of: .routines) == [.exercise("press", from: "DIA1")])
        #expect(model.path(of: .progress) == [.allExercises, .exercise("curl", from: nil)])
        #expect(model.path(of: .history).isEmpty)
    }

    @Test("tocar otra vez la pestaña vacía su pila, y solo la suya")
    func reselectEmptiesThePath() {
        let model = NavigationModel()
        model.open(.catalog)
        model.select(.progress)
        model.open(.month(YearMonth(of: SyncFixtures.today)))
        model.select(.progress)
        #expect(model.path(of: .progress).isEmpty)
        #expect(model.path(of: .routines) == [.catalog])
    }

    @Test("ir a la entrada de una pestaña desde otra pantalla no cuenta como volver a tocarla", arguments: AppTab.allCases)
    func show(tab: AppTab) {
        let model = NavigationModel()
        model.open(.allExercises, in: tab)
        model.show(tab)
        #expect(model.selectedTab == tab)
        #expect(model.path(of: tab).isEmpty)
        #expect(model.reselection == nil)
    }

    // MARK: - El entreno en curso

    @Test("el entreno se abre justo encima de Entrenar, aunque se estuviera mirando otra cosa, y una sola vez")
    func showWorkout() {
        let model = NavigationModel()
        model.open(.exercise("press", from: "DIA1"))
        model.select(.progress)
        model.showWorkout(true)
        model.showWorkout(true)
        #expect(model.path(of: .routines) == [.workout])
        #expect(model.selectedTab == .progress)
    }

    @Test("la ficha se abre encima del entreno, y volver de ella no sale de él")
    func exerciseOnTopOfTheWorkout() {
        let model = NavigationModel()
        model.showWorkout(true)
        model.open(.exercise("press", from: "DIA1"))
        #expect(model.isWorkoutOpen)
        model.showWorkout(true)
        #expect(model.path(of: .routines) == [.workout, .exercise("press", from: "DIA1")])
        model.setPath([.workout], of: .routines)
        #expect(model.isWorkoutOpen)
        model.setPath([], of: .routines)
        #expect(!model.isWorkoutOpen)
    }

    @Test("al terminar se vuelve a Entrenar, también con una ficha encima; sin entreno no toca la pila")
    func hideWorkout() {
        let model = NavigationModel()
        model.showWorkout(true)
        model.open(.exercise("press", from: "DIA1"))
        model.showWorkout(false)
        #expect(model.path(of: .routines).isEmpty)
        model.open(.exercise("curl", from: nil))
        model.showWorkout(false)
        #expect(model.path(of: .routines) == [.exercise("curl", from: nil)])
    }
}
