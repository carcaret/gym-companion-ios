import Domain
import Presentation
import SwiftUI
import ViewModels

/// La pestaña Entrenar: lo que toca hoy (o el día que se elija). El entreno en curso va empujado encima
/// (`AppRoute.workout`). Solo pinta `TodayModel`.
struct TodayScreen: View {
    @Environment(\.look) private var look
    @Bindable var model: TodayModel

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
        // En la barra, a la altura de la nube. En la cabecera, al desplazarla quedaban debajo de la barra, que
        // es transparente pero se lleva el toque: había que tocar dos veces (vídeo del usuario, 2026-12-31).
        .toolbar {
            if let day = model.day {
                ToolbarItem(placement: .topBarLeading) { dayPicker(day) }
                    .sharedBackgroundVisibility(.hidden)
            }
        }
    }

    private func header(_ day: TodayModel.Day) -> some View {
        DayHeader(day.name, overline: day.overline, subtitle: day.contents, day: day.tint, action: { startButton(day) })
    }

    private func dayPicker(_ day: TodayModel.Day) -> some View {
        // Sin desplazarse (`PillRow`): en la barra, un `ScrollView` se encoge y solo se ve media píldora.
        HStack(spacing: 6) {
            ForEach(model.dayOptions) { option in
                ChoicePill(title: option.name, isSelected: option.isSelected, day: day.tint) { model.select(option.id) }
                    .accessibilityIdentifier(AccessibilityID.routine(option.id.rawValue))
            }
        }
        .fixedSize()
        // La barra las mete 24 pt; así quedan en el margen de la pantalla, encima del nombre.
        .padding(.leading, -8)
        // Tienen debajo la cabecera, pero no están dentro de ella.
        .environment(\.lookPlace, .header)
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
            SectionTitle(title: TodayText.planTitle, detail: TodayText.planDetail).padding(.bottom, 4)
            // Por posición: un cambio pendiente puede dejar un ejercicio repetido (`PendingSwap.consume`).
            ForEach(Array(day.exercises.enumerated()), id: \.offset) { index, exercise in
                if index > 0 { RowLine() }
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
