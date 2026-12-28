import Domain
import Presentation
import SwiftUI
import ViewModels

/// La pestaña Entrenar: lo que toca hoy (o el día que se elija) y, empujado encima, el entreno en curso.
/// Solo pinta `TodayModel`.
struct TodayScreen: View {
    @Environment(\.look) private var look
    @Bindable var model: TodayModel
    let rest: RestModel

    var body: some View {
        ScrollView {
            if let day = model.day {
                VStack(spacing: 16) {
                    header(day)
                    if let note = day.pendingNote {
                        Text(note)
                            .scaledFont(14, .medium)
                            .foregroundStyle(Color(look.color(day.tint)))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                    }
                    if day.exercises.isEmpty {
                        // La primera vez: qué hacer, en vez de una pantalla en blanco.
                        ContentUnavailableView(TodayText.emptyRoutineTitle, systemImage: "dumbbell",
                                               description: Text(TodayText.emptyRoutineMessage))
                    } else {
                        plan(day)
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .dayHeaderNavigation(TodayText.tab)
        // El entreno entra empujado: se vuelve con la flecha de la barra o deslizando desde el borde,
        // como en cualquier app de iOS. Volver no lo termina: se sigue desde aquí.
        .navigationDestination(isPresented: Binding(presentedWhile: { model.isWorkoutPresented }, onDismiss: { model.leaveWorkout() })) {
            // Su propia vista, que lee el modelo: construida aquí, el cambio le llegaba sin la
            // animación y las tarjetas se abrían de golpe (vídeo del CI, 2026-10-27).
            WorkoutPushedScreen(model: model, rest: rest)
                .syncToolbar()
                .screenBackground()
        }
    }

    private func header(_ day: TodayModel.Day) -> some View {
        DayHeader(day.name, overline: day.overline, subtitle: day.contents, day: day.tint, top: { dayPicker(day) }, action: { startButton(day) })
    }

    private func dayPicker(_ day: TodayModel.Day) -> some View {
        // Con letra grande no caben a lo ancho.
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(model.dayOptions) { option in
                    Button { model.select(option.id) } label: { Text(option.name) }
                        .buttonStyle(.dayPill(.small(isProminent: option.isSelected), day.tint))
                        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
                        .accessibilityIdentifier(AccessibilityID.routine(option.id.rawValue))
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    /// «Empezar» o, con un entreno en curso, «Seguir con el entreno», también si es de otro día.
    private func startButton(_ day: TodayModel.Day) -> some View {
        Button { Task { await model.requestStart() } } label: {
            Text(model.hasActiveWorkout ? TodayText.resume : TodayText.start).frame(maxWidth: .infinity)
        }
        .buttonStyle(.dayPill(.primary, day.tint))
        .accessibilityIdentifier(model.hasActiveWorkout ? AccessibilityID.resumeWorkout : AccessibilityID.startWorkout)
        // Colgado del botón: en iOS 26 el diálogo sale como globo que apunta a su vista.
        // `presenting` le pasa el aviso a la acción: SwiftUI lo cierra antes.
        .confirmationDialog(model.replacePrompt?.title ?? "", isPresented: Binding(presentedWhile: { model.replacePrompt != nil }, onDismiss: { model.cancelReplace() }), titleVisibility: .visible, presenting: model.replacePrompt) { prompt in
            Button(TodayText.replaceConfirm, role: .destructive) { Task { await model.confirmReplace(prompt) } }
            Button(FormText.cancel, role: .cancel) { model.cancelReplace() }
        } message: { prompt in
            Text(prompt.message)
        }
    }

    private func plan(_ day: TodayModel.Day) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(TodayText.planTitle)
                    .scaledFont(20, .bold)
                    .foregroundStyle(Color(look.text))
                Text(TodayText.planDetail)
                    .scaledFont(14)
                    .foregroundStyle(Color(look.secondaryText))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, 4)
            // Por posición: un cambio pendiente puede dejar un ejercicio repetido (`PendingSwap.consume`).
            ForEach(Array(day.exercises.enumerated()), id: \.offset) { index, exercise in
                if index > 0 { Rectangle().fill(Color(look.line)).frame(height: 1) }
                NavigationLink(value: AppRoute.exercise(exercise.exerciseID, from: day.id)) {
                    PlannedExerciseRow(exercise: exercise, day: day.tint)
                }
                .buttonStyle(DimmedButtonStyle())
                .accessibilityLabel(exercise.spoken)
                .accessibilityIdentifier(AccessibilityID.plannedExercise(exercise.exerciseID.rawValue))
            }
        }
        .padding(.horizontal, 16)
    }
}

/// El entreno en curso, empujado sobre Entrenar.
private struct WorkoutPushedScreen: View {
    let model: TodayModel
    let rest: RestModel

    var body: some View {
        ActiveWorkoutView(model: model, rest: rest).navigationTitle(model.title)
    }
}
