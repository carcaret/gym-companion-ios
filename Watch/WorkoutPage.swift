import Domain
import Presentation
import SwiftUI
import ViewModels

/// La página del entreno. Durante la serie: arriba, el pulso, en la fila de la hora que pone watchOS;
/// el tiempo, que se toca (o el doble toque) para descansar; debajo, el ejercicio, que se toca para
/// ver todos, y sus casillas, para cambiar las reps. Descansando, la pantalla entera es el descanso, con
/// el pulso en su esquina, y un toque en cualquier sitio lo termina.
/// Con la muñeca bajada, lo mismo atenuado.
///
/// Los ejercicios son las páginas de un `ScrollView`. Descansando, la corona (o el dedo) las pasa sola;
/// durante la serie está bloqueado, porque la corona se giraba sin querer con la muñeca, y se pasa
/// deslizando el dedo (`swipe`): SwiftUI no deja bloquear solo la corona. Es el mismo
/// y mide lo mismo en la serie y en el descanso, donde solo cambia lo que pinta cada página: si fuera
/// otro o cambiara de alto, al recolocarse podría dar por visto un ejercicio que no es.
///
/// Sin barra de navegación: el pulso en ella dejaba unos 30 pt vacíos encima del tiempo, y al lado
/// del tiempo no cabe (con «22:22» y «toca para descansar» la fila no llega). La página ocupa toda
/// la pantalla y el pulso va en la franja de la hora (foto del reloj, 2026-10-30).
struct WorkoutPage: View {
    @Environment(\.look) private var look
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let model: WatchModel

    /// Lo que sube el tiempo dentro de la franja de la hora, que debajo del pulso está vacía.
    private static let clockRowOverlap: CGFloat = 12
    /// Lo que ocupan los puntos de las páginas.
    private static let pageDotsHeight: CGFloat = 12

    var body: some View {
        GeometryReader { proxy in
            // Todo depende del segundo: el descanso empieza y acaba (también solo, a 2:30) y el
            // ejercicio que se mira con la corona vuelve al suyo.
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                page(model.time, clockRowHeight: proxy.safeAreaInsets.top)
            }
            // De arriba abajo: arriba, el pulso entra en la franja de la hora; abajo, los ejercicios
            // llegan a los puntos de las páginas (con el margen de watchOS se cortaban unos 30 pt antes).
            .ignoresSafeArea(edges: [.top, .bottom])
        }
        .sheet(isPresented: Binding(presentedWhile: { model.isExerciseListPresented }, onDismiss: { model.closeExerciseList() })) {
            ExerciseListView(model: model)
        }
        .sheet(isPresented: Binding(presentedWhile: { model.repsDial != nil }, onDismiss: { model.cancelReps() })) {
            if let dial = model.repsDial { RepsDialView(model: model, dial: dial) }
        }
    }

    private func page(_ time: WatchModel.Time, clockRowHeight: CGFloat) -> some View {
        let isResting = time.restPhase != .idle
        return VStack(alignment: .leading, spacing: 0) {
            HeartRateLabel(heartRate: model.metrics.heartRate)
                .accessibilityIdentifier(AccessibilityID.watchHeartRate)
                .inClockRow(height: clockRowHeight)
                .padding(.bottom, -Self.clockRowOverlap)
            Button {
                model.tapRest()
            } label: {
                WorkoutTimeRow(time: time, day: model.workoutTint, isDimmed: isLuminanceReduced)
            }
            .buttonStyle(.wholeArea)
            .handGestureShortcut(.primaryAction)
            .centeredInRow()
            .accessibilityIdentifier(AccessibilityID.watchRest)
            .accessibilityValue(isResting ? time.rest : "")
            .accessibilityHint(time.restHint)
            exercises(time, isResting: isResting)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            if isResting {
                RestRing(progress: time.restProgress, day: model.workoutTint, isDimmed: isLuminanceReduced,
                         clockCenter: clockRowHeight / 2)
                    .ignoresSafeArea()
            }
        }
    }

    private func exercises(_ time: WatchModel.Time, isResting: Bool) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(model.exercises) { exercise in
                    Button {
                        if isResting { model.tapRest() } else { model.openExerciseList() }
                    } label: {
                        exercisePage(exercise, isResting: isResting)
                            .padding(.bottom, Self.pageDotsHeight)
                    }
                    .buttonStyle(.wholeArea)
                    .overlayPreferenceValue(SeriesRowKey.self) { row in
                        if !isResting, let row { SeriesButtons(model: model, exercise: exercise, row: row) }
                    }
                    .centeredInRow()
                    .accessibilityHint(isResting ? time.restHint : WatchText.openExercisesHint)
                    .containerRelativeFrame(.vertical)
                    .id(exercise.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: exercisePosition)
        .scrollDisabled(!isResting)
        .modifier(SwipeVariant(swipe: swipe, mask: isResting ? .subviews : .all))
        .clipShape(Rectangle())
        .accessibilityIdentifier(AccessibilityID.watchExercises)
        .overlay {
            // Encima de los ejercicios que pasan, tapando la mitad que ocupa; los toques le llegan al
            // de debajo.
            if isResting {
                halves {
                    RestCount(time: time, day: model.workoutTint, isDimmed: isLuminanceReduced)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(look.background))
                } bottom: {
                    Color.clear
                }
                // El mismo alto que cada página: si no, su mitad baja más y corta el nombre del ejercicio.
                .padding(.bottom, Self.pageDotsHeight)
                .allowsHitTesting(false)
            }
        }
    }

    /// Con prioridad sobre los botones de la tarjeta: si no, al soltar se abriría la lista.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: ExerciseSwipe.minimumDistance)
            .onEnded { drag in
                withAnimation(.snappy) {
                    model.swipeExercise(horizontal: drag.translation.width, vertical: drag.translation.height)
                }
            }
    }

    @ViewBuilder
    private func exercisePage(_ exercise: WatchModel.Exercise, isResting: Bool) -> some View {
        if isResting {
            halves {
                Color.clear
            } bottom: {
                RestingExercise(exercise: exercise, isDimmed: isLuminanceReduced)
            }
        } else {
            ExerciseCard(exercise: exercise, day: model.workoutTint, isDimmed: isLuminanceReduced)
        }
    }

    /// El reparto del descanso: la mitad de arriba para el tiempo y la de abajo para el ejercicio.
    private func halves(@ViewBuilder top: () -> some View, @ViewBuilder bottom: () -> some View) -> some View {
        VStack(spacing: 0) {
            top().frame(maxHeight: .infinity)
            bottom().frame(maxHeight: .infinity)
        }
    }

    /// El ejercicio a la vista es el del modelo: si un entreno nuevo vuelve al primero, o se deja de
    /// mirar otro en el descanso, la lista también.
    private var exercisePosition: Binding<Int?> {
        Binding(
            get: { model.visibleExerciseIndex },
            set: { index in
                if let index { model.turnCrown(to: index) }
            }
        )
    }
}

/// Solo para la prueba: cómo se pone el gesto.
private struct SwipeVariant<G: Gesture>: ViewModifier {
    let swipe: G
    let mask: GestureMask

    @ViewBuilder
    func body(content: Content) -> some View {
        switch LaunchArgument.watchSwipe.value(in: ProcessInfo.processInfo.arguments) {
        case "simultaneo": content.simultaneousGesture(swipe, including: mask)
        case "normal": content.gesture(swipe, including: mask)
        default: content.highPriorityGesture(swipe, including: mask)
        }
    }
}
