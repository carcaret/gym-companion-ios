import Presentation
import SwiftUI
import ViewModels

/// La página del entreno. Durante la serie: arriba, el pulso, en la fila de la hora que pone watchOS;
/// el tiempo, que se toca (o el doble toque) para descansar; debajo, el ejercicio, que se toca para
/// ver todos. Descansando, la pantalla entera es el descanso, con el tiempo del entreno pequeño en el sitio
/// del pulso, y un toque en cualquier sitio lo termina.
/// Con la muñeca bajada, lo mismo atenuado.
///
/// Los ejercicios son las páginas de un `ScrollView`, que la corona (o el dedo) pasa sola. Es el mismo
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
    }

    private func page(_ time: WatchModel.Time, clockRowHeight: CGFloat) -> some View {
        let isResting = time.restPhase != .idle
        return VStack(alignment: .leading, spacing: 0) {
            Group {
                if isResting { workoutTime(time) } else { heartRate }
            }
            .frame(height: clockRowHeight)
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
                RestRing(progress: time.restProgress, day: model.workoutTint, isDimmed: isLuminanceReduced)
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

    private var heartRate: some View {
        HStack(spacing: 3) {
            Image(systemName: "heart.fill")
            Text(model.metrics.heartRate)
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(Theme.redSoft)
        // Tan lejos del borde como la hora del suyo: pegado, la esquina redonda lo cortaba.
        .padding(.leading, 12)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.watchHeartRate)
    }

    /// El tiempo del entreno mientras se descansa. Con el cronómetro delante y en el color del día, para no
    /// confundirlo con la hora, que está enfrente.
    private func workoutTime(_ time: WatchModel.Time) -> some View {
        HStack(spacing: 3) {
            Image(systemName: "stopwatch")
            Text(time.elapsed)
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(Color(look.color(model.workoutTint)))
        .opacity(isLuminanceReduced ? Theme.wristDownOpacity : 1)
        // Como el pulso, lejos de la esquina redonda.
        .padding(.leading, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WatchText.workoutTime)
        .accessibilityValue(time.elapsed)
        .accessibilityIdentifier(AccessibilityID.watchWorkoutTime)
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
