import Presentation
import SwiftUI
import ViewModels

/// La raíz: las pestañas, cada una con su pila de navegación y el indicador de sincronización en la
/// barra, y las pantallas que se empujan desde cualquiera de ellas (`AppRoute`). Ajustes no es una
/// pestaña: es una hoja que abre el indicador (decisión del usuario, 2026-10-26).
struct RootView: View {
    let root: CompositionRoot
    @Bindable var navigation: NavigationModel
    /// La pestaña visible, para volver a ella si iOS cierra la app (repaso de la HIG, 2026-10-28).
    @SceneStorage("pestana") private var savedTab: String?

    init(root: CompositionRoot) {
        self.root = root
        navigation = root.navigation
    }

    var body: some View {
        // Si los datos no se pueden leer, la app no sale vacía como si no hubiera nada: en lugar de
        // las pestañas, lo dice y ofrece reintentar o descargarlos de GitHub (2026-10-27).
        Group {
            if root.model.loadError != nil {
                DataLoadErrorView(model: root.model, sync: root.sync)
            } else {
                tabs
            }
        }
        .alert(DataErrorText.saveTitle, isPresented: Bindable(root.model).isSaveErrorPresented) {
            Button(DataErrorText.notNow, role: .cancel) {}
            Button(DataErrorText.retry) { Task { await root.model.retrySave() } }
        } message: {
            Text(DataErrorText.saveMessage)
        }
        .syncPresentation(root.sync,
                          isActive: !root.sync.isSettingsPresented && !root.sync.isSessionEditorPresented)
        .sheet(isPresented: Bindable(root.sync).isSettingsPresented) {
            NavigationStack { SettingsScreen(model: root.settings) }
                .syncPresentation(root.sync)
        }
        // Para la nube de cada pantalla (`syncToolbar`).
        .environment(root.sync)
        // Para abrir una ficha desde una tarjeta (`ExerciseCardView`).
        .environment(navigation)
        .environment(\.bubbleDuration, root.bubbleDuration)
        // Sin `.tint`: el azul de la app es el color de acento (`AccentColor`) y el sistema lo pone
        // donde toca. En iOS 26 la barra va en monocromo (la ✕, la flecha de volver, «Editar») y la
        // ✓ con el color; un `.tint` aquí teñía también la barra (repaso de la HIG, 2026-10-28).
        .preferredColorScheme(.dark)
        // La app está solo en español: selectores de fecha y ejes de las gráficas también.
        .environment(\.locale, Locale(identifier: "es_ES"))
        // Letra grande del iPhone (Dynamic Type) hasta el primer tamaño de accesibilidad: más allá
        // las filas de las tarjetas ya no caben en el ancho de un iPhone.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// Las pestañas, cada una con su pila.
    private var tabs: some View {
        // Por `select`, que distingue tocar otra pestaña de volver a tocar la activa.
        TabView(selection: Binding(get: { navigation.selectedTab }, set: { navigation.select($0) })) {
            Tab(TodayText.tab, systemImage: "dumbbell", value: AppTab.routines) {
                stack(.routines) { TodayScreen(model: root.today) }
            }
            Tab(HistoryText.title, systemImage: "clock", value: AppTab.history) {
                stack(.history) { HistoryScreen(model: root.history, sync: root.sync) }
            }
            Tab(ProgressText.title, systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                stack(.progress) { ProgressScreen(model: root.progress, month: root.monthSummary) }
            }
        }
        // Como en iOS: cambiar de pestaña conserva su pantalla, y tocar otra vez la pestaña activa
        // vuelve a la de entrada (decisión del usuario, 2026-10-25). Nunca en el `onAppear` de la
        // pantalla: ese salta también al empezar a deslizar para volver, y cerraba el detalle de
        // golpe en mitad del gesto. La pila la vacía `NavigationModel`; aquí, lo que lleva cada modelo.
        .onAppear { navigation.restore(savedTab) }
        .onChange(of: navigation.selectedTab) { _, tab in savedTab = tab.rawValue }
        .onChange(of: navigation.reselection) { _, reselection in
            guard let tab = reselection?.tab else { return }
            switch tab {
            case .routines: root.today.reselect()
            case .history, .progress: break  // no llevan nada propio que cerrar
            }
        }
        // El entreno es de `TodayModel` (se empieza y se termina también desde el reloj) y su sitio en la
        // pila, de `NavigationModel`: lo que cambia en uno pasa al otro.
        .onChange(of: root.today.isWorkoutPresented, initial: true) { _, isPresented in navigation.showWorkout(isPresented) }
        .onChange(of: navigation.isWorkoutOpen) { _, isOpen in if !isOpen { root.today.leaveWorkout() } }
    }

    private func stack(_ tab: AppTab, @ViewBuilder _ content: () -> some View) -> some View {
        NavigationStack(path: Binding(get: { navigation.path(of: tab) }, set: { navigation.setPath($0, of: tab) })) {
            // Título pequeño en toda la app (decisión del usuario, 2026-10-28): lo empujado lo hereda.
            content()
                .syncToolbar()
                .navigationBarTitleDisplayMode(.inline)
                .screenBackground()
                .navigationDestination(for: AppRoute.self) { route in
                    destination(route).screenBackground()
                }
        }
    }

    /// Las pantallas compartidas, iguales en todas las pestañas, con la nube. La de una sesión la trae
    /// ella, con «Editar» al lado.
    @ViewBuilder private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .workout: WorkoutPushedScreen(model: root.today, rest: root.rest).syncToolbar()
        case .session(let date): SessionScreen(model: root.session(date), sync: root.sync)
        case .exercise(let exercise, let routine, let day): ExerciseScreen(model: root.exercise(exercise, from: routine, on: day)).syncToolbar()
        case .allExercises: AllExercisesScreen(model: root.allExercises()).syncToolbar()
        case .catalog: CatalogScreen(model: root.catalog).syncToolbar()
        case .group(let group): GroupScreen(model: root.group(group)).syncToolbar()
        case .month(let month): MonthSummaryScreen(model: root.monthSummary(of: month)).syncToolbar()
        }
    }
}
