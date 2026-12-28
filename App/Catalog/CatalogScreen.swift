import Domain
import Presentation
import SwiftUI
import ViewModels

/// La lista del catálogo (`AppRoute.catalog`) por grupos, con buscador, y el editor de cada ejercicio. Una `List` de
/// iOS con sus filas y sus secciones (cada una con su número de ejercicios), con los colores de la
/// app, como Ajustes; antes eran las filas tarjeta de la PWA (2026-10-27).
struct CatalogScreen: View {
    @Environment(\.look) private var look
    @Bindable var model: CatalogModel

    var body: some View {
        List {
            ForEach(model.sections) { section in
                Section {
                    ForEach(section.rows) { row in
                        Button { model.edit(row.exerciseID) } label: {
                            CatalogRow(name: row.name, secondaries: row.secondaries)
                        }
                        .listRowBackground(Color(look.surface))
                    }
                } header: {
                    HStack(spacing: 6) {
                        Text(section.title)
                        Text("\(section.rows.count)").foregroundStyle(Color(look.secondaryText))
                    }
                }
            }
        }
        .overlay {
            if model.sections.isEmpty {
                if model.query.isEmpty {
                    ContentUnavailableView(CatalogText.empty, systemImage: "dumbbell")
                } else {
                    ContentUnavailableView.search(text: model.query)
                }
            }
        }
        .searchable(text: $model.query, prompt: FormText.searchExercise)
        .navigationTitle(CatalogText.title)
        // Lo que decía la tarjeta de Progreso: el total y los que no tienen grupo.
        .navigationSubtitle(model.summary)
        .screenBackground()
        .keyboardDismissal()
        .onDisappear { model.leave() }
        .sheet(isPresented: Binding(presentedWhile: { model.editor != nil }, onDismiss: { model.closeEditor() })) {
            CatalogEditor(model: model)
        }
    }
}

/// El nombre y sus grupos secundarios: en una línea o, si no caben (letra grande, nombre largo), debajo.
private struct CatalogRow: View {
    @Environment(\.look) private var look
    let name: String
    let secondaries: [String]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                title
                Spacer(minLength: 0)
                chips
            }
            VStack(alignment: .leading, spacing: 6) {
                title
                chips
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    private var title: some View {
        Text(name).foregroundStyle(Color(look.text)).multilineTextAlignment(.leading)
    }

    private var chips: some View {
        HStack(spacing: 10) {
            ForEach(secondaries, id: \.self) { CatalogChip(text: $0) }
        }
    }
}

/// Un grupo secundario (`.catalog-chip-ind`): una píldora, como las opciones sin elegir.
private struct CatalogChip: View {
    @Environment(\.look) private var look
    let text: String

    var body: some View {
        Text(text)
            .scaledFont(11, .semibold)
            .lineLimit(1)
            .foregroundStyle(Color(look.accent))
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(Color(look.surface2), in: .capsule)
    }
}

private struct CatalogEditor: View {
    @Bindable var model: CatalogModel

    var body: some View {
        NavigationStack {
            Form {
                Section(CatalogText.nameLabel) {
                    TextField(CatalogText.nameLabel, text: Binding(get: { model.editor?.name ?? "" }, set: { model.editor?.name = $0 }))
                }
                Section(CatalogText.groupLabel) {
                    MuscleGroupPicker(selection: Binding(get: { model.editor?.group }, set: { model.setGroup($0) }))
                }
                Section {
                    ForEach(model.chips) { chip in
                        Toggle(chip.title, isOn: Binding(get: { chip.isOn }, set: { _ in model.toggleSecondary(chip.group) }))
                            .disabled(!chip.isEnabled)
                    }
                } header: {
                    Text(CatalogText.secondaryLabel)
                } footer: {
                    Text(CatalogText.secondaryHint)
                }
            }
            .navigationTitle(CatalogText.editorTitle)
            .interactiveDismissDisabled(model.hasChanges)
            .screenBackground()
            .keyboardDismissal()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // ✕ y ✓ de iOS 26, como todas las hojas de la app (decisión del usuario, 2026-10-28).
                ToolbarItem(placement: .cancellationAction) {
                    // Con cambios, pregunta antes de tirarlos, como las demás hojas.
                    Button(role: .close) { model.requestClose() }
                        .discardChangesDialog(isPresented: model.isDiscardPromptPresented,
                                              discard: model.discardChanges, keep: model.keepEditing)
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton { Task { await model.save() } }
                        .disabled(!model.canSave)
                }
            }
        }
    }
}
