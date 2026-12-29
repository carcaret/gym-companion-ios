import Domain
import Presentation
import SwiftUI
import ViewModels

/// Elegir un ejercicio para añadir o cambiar: una hoja con búsqueda y, al cambiar, una sección para
/// el grupo del ejercicio y otra para el resto. Arriba, fijo, si es solo hoy o siempre; abajo, crear
/// uno nuevo.
struct ExercisePickerSheet: View {
    @Bindable var model: ExercisePickerModel

    var body: some View {
        NavigationStack {
            List {
                if let content = model.content {
                    if let kept = content.keptSwap {
                        Section(TodayText.keepSwapSection) {
                            Button(kept.label) { Task { await model.choose(kept.exercise) } }
                                .accessibilityIdentifier(AccessibilityID.keepSwap)
                        }
                    }
                    ForEach(content.sections, id: \.title) { section in
                        Section {
                            ForEach(section.rows) { row in
                                Button { Task { await model.choose(row.id) } } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(row.exercise.name)
                                        if let detail = row.detail {
                                            Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                        }
                                    }
                                }
                                .foregroundStyle(.primary)
                            }
                        } header: {
                            if let title = section.title { Text(title) }
                        }
                    }
                    // Con algo buscado que no existe, se crea de un toque; sin búsqueda, en su pantalla
                    // (repaso de la HIG, 2026-10-28: antes, una alerta con un campo).
                    if let label = content.searchCreateLabel {
                        Button(label) { Task { await model.createFromSearch() } }
                            .accessibilityIdentifier(AccessibilityID.createFromSearch)
                    } else if content.offersNewExercise {
                        Button(TodayText.createExercise) { model.openCreate() }
                            .accessibilityIdentifier(AccessibilityID.createExercise)
                    }
                }
            }
            // «Solo hoy» y «Siempre» ordenan distinto: las filas se recolocan, la hoja no se mueve.
            .animation(.default, value: model.scope)
            // Fuera de la lista: elegido antes de tocar un ejercicio, tiene que verse siempre.
            .safeAreaBar(edge: .top) {
                if model.content?.offersScope == true {
                    Picker(TodayText.scopeLabel, selection: $model.scope) {
                        ForEach(ExerciseScope.allCases, id: \.self) { Text(TodayText.scope($0)) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
            }
            .searchable(text: $model.query, prompt: FormText.searchExercise)
            .screenBackground()
            .keyboardDismissal()
            .navigationTitle(model.content?.title ?? "")
            .navigationSubtitle(model.content?.subtitle ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Solo para elegir: la ✕ de iOS 26, sin ✓.
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { model.close() } }
            }
            .navigationDestination(isPresented: $model.isCreatePresented) { CreateExerciseForm(model: model) }
        }
        // Siempre grande: a media altura, al cerrarse el teclado la hoja se encogía, la fila se
        // movía bajo el dedo e iOS cancelaba el toque (vídeo del CI y el iPhone, 2026-10-27).
        .presentationDetents([.large])
    }
}

/// Crear un ejercicio nuevo sin nada buscado, empujado en el selector: el nombre y el grupo, como el
/// editor del catálogo. Se vuelve con la flecha; la ✓ lo crea y lo pone en el entreno.
struct CreateExerciseForm: View {
    @Environment(\.look) private var look
    @Bindable var model: ExercisePickerModel
    @FocusState private var nameFocused: Bool

    var body: some View {
        Form {
            Section {
                TextField(TodayText.createNamePlaceholder, text: $model.createName)
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit { Task { await model.createExercise() } }
                    .accessibilityIdentifier(AccessibilityID.createName)
            } header: {
                Text(TodayText.createNameLabel)
            } footer: {
                // Ya existe: lo dice aquí, debajo del nombre.
                if let message = model.createMessage { Text(message).foregroundStyle(Color(look.warning)) }
            }
            Section(CatalogText.groupLabel) {
                MuscleGroupPicker(selection: $model.createGroup)
            }
        }
        .screenBackground()
        .keyboardDismissal()
        .navigationTitle(TodayText.createExercise)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ConfirmButton { Task { await model.createExercise() } }
                    .disabled(!model.canCreateExercise)
                    .accessibilityIdentifier(AccessibilityID.createConfirm)
            }
        }
        .onAppear { nameFocused = true }
    }
}
