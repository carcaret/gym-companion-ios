import Domain
import Presentation
import SwiftUI
import ViewModels

/// La pestaña Entrenar: el selector y, empujados encima, la vista previa y el entreno en curso. Solo
/// pinta `TodayModel`.
struct TodayScreen: View {
    @Bindable var model: TodayModel
    let rest: RestModel

    var body: some View {
        // La vista previa y el entreno entran empujados sobre el selector: se vuelve con la flecha de
        // la barra o deslizando desde el borde, como en cualquier app de iOS. Un solo destino para los
        // dos: al empezar cambia lo de dentro, sin cerrar una pantalla y abrir otra.
        selector
            .navigationTitle(TodayText.selectorTitle)
            .navigationDestination(isPresented: Binding(presentedWhile: { isPushed }, onDismiss: { leave() })) {
                // Su propia vista, que lee el modelo: construida aquí, el cambio le llegaba sin la
                // animación y las tarjetas se abrían de golpe (vídeo del CI, 2026-10-27).
                TodayPushedScreen(model: model, rest: rest)
                    .syncToolbar()
                    .screenBackground()
            }
    }

    private var isPushed: Bool {
        if case .preview = model.stage { true } else { model.isWorkoutPresented }
    }

    /// Volver no termina el entreno: se sigue desde el selector.
    private func leave() {
        if model.hasActiveWorkout { model.leaveWorkout() } else { model.backToSelector() }
    }

    /// Una `List` de iOS con las tarjetas de la PWA como filas (`cardRow`).
    private var selector: some View {
        // Sin la frase «Selecciona una rutina para entrenar» de la PWA: el título y las tarjetas
        // ya lo dicen (decisión del usuario, 2026-10-27).
        List {
            // Con uno en curso, solo seguirlo: no se empieza otro sin terminarlo. Provisional (#134).
            if model.hasActiveWorkout {
                Button { model.resumeWorkout() } label: {
                    Text(TodayText.resume).scaledFont(15, .semibold).foregroundStyle(Theme.accentLight).card(padding: 20)
                }
                .buttonStyle(.card)
                .accessibilityIdentifier(AccessibilityID.resumeWorkout)
                .cardRow()
            } else {
                routines
            }
        }
        .listStyle(.plain)
        .screenBackground()
    }

    private var routines: some View {
        ForEach(model.routineRows, id: \.id) { row in
            Button { model.select(row.id) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.title)
                        .scaledFont(15, .semibold)
                        .foregroundStyle(Theme.color(row.tint) ?? Theme.text)
                    Text(row.subtitle).scaledFont(12).foregroundStyle(Theme.textSecondary).lineLimit(2)
                    if let note = row.pendingNote {
                        Text(note).scaledFont(12, .medium).foregroundStyle(Theme.accent).padding(.top, 4)
                    }
                }
                .card(padding: 20, stripe: Theme.color(row.tint))
                .contentShape(.rect)
            }
            .buttonStyle(.card)
            .accessibilityIdentifier(AccessibilityID.routine(row.id.rawValue))
            .cardRow()
        }
    }
}

/// Lo empujado sobre el selector: el entreno en curso o, sin él, la vista previa.
private struct TodayPushedScreen: View {
    let model: TodayModel
    let rest: RestModel

    var body: some View {
        if model.hasActiveWorkout {
            ActiveWorkoutView(model: model, rest: rest).navigationTitle(model.title)
        } else {
            RoutinePreview(model: model)
                .navigationTitle(model.title)
                .navigationSubtitle(model.subtitle ?? "")
        }
    }
}
