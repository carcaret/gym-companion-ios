import Domain
import Presentation
import SwiftUI
import ViewModels

/// Todos los ejercicios con historial (`AppRoute.allExercises`, #137): los filtros (cada rutina y los
/// antiguos), la lista con lo último que se hizo, que abre la ficha de cada uno, y el botón del catálogo.
/// Solo pinta `AllExercisesModel`.
struct AllExercisesScreen: View {
    @Environment(\.look) private var look
    @State private var model: AllExercisesModel

    /// El modelo es de esta pantalla: se queda el primero, aunque la pila la vuelva a construir.
    init(model: AllExercisesModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        let rows = model.rows
        ScrollView {
            VStack(spacing: 12) {
                filters
                VStack(spacing: 8) {
                    summary
                    if let reason = model.emptyReason {
                        empty(reason)
                    } else {
                        ListCard {
                            ForEach(rows) { row in
                                if row.id != rows.first?.id { ListSeparator(inset: AllExercisesRow.separatorInset(look)) }
                                AllExercisesRow(row: row)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 12)
        }
        // Siempre a la vista: en una pantalla empujada iOS lo esconde hasta tirar de la lista.
        .searchable(text: $model.query, placement: .navigationBarDrawer(displayMode: .always), prompt: FormText.searchExercise)
        .navigationTitle(ProgressText.allExercises)
        .keyboardDismissal()
    }

    /// En una línea que se desplaza: con letra grande no caben los cuatro.
    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(model.filters) { option in
                    Button(option.title) { model.toggle(option.filter) }
                        .buttonStyle(.dayPill(.small(isProminent: option.isSelected), option.day))
                        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
                        .accessibilityIdentifier(AccessibilityID.allExercisesFilter(option.title))
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    /// Cuántos se ven y el catálogo, que tiene también los que no se han hecho nunca (#137; hasta el
    /// rediseño, en la barra de Progreso).
    private var summary: some View {
        HStack {
            Text(model.countText).scaledFont(14).foregroundStyle(Color(look.secondaryText))
            Spacer()
            NavigationLink(value: AppRoute.catalog) {
                Label(CatalogText.open, systemImage: "list.bullet")
            }
            .buttonStyle(.dayPill(.small(isProminent: false), nil))
            .accessibilityLabel(CatalogText.openLabel)
            .accessibilityIdentifier(AccessibilityID.catalogButton)
        }
        .padding(.leading, 16)
    }

    @ViewBuilder private func empty(_ reason: AllExercisesModel.EmptyReason) -> some View {
        switch reason {
        case .noHistory:
            ContentUnavailableView(ProgressText.noExercises, systemImage: "dumbbell", description: Text(ProgressText.noExercisesMessage))
        case .noFormer:
            ContentUnavailableView(ProgressText.noFormer, systemImage: "clock", description: Text(ProgressText.noFormerMessage))
        case .noMatches:
            ContentUnavailableView.search(text: model.query)
        }
    }
}

/// Lo último que se hizo de un ejercicio: el peso, en el color del día, y las reps; en los antiguos,
/// además, cuándo fue.
private struct AllExercisesRow: View {
    @Environment(\.look) private var look
    let row: AllExercisesModel.Row

    var body: some View {
        ExerciseLinkRow(route: row.route, name: row.name, group: row.group, day: row.day) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let weight = row.weight {
                    Text(weight).scaledNumber(14, .semibold).foregroundStyle(Color(look.color(row.day))).fixedSize()
                    Text(verbatim: "·").scaledNumber(14, .regular)
                }
                Text(row.reps).scaledNumber(14, .regular)
            }
            .foregroundStyle(Color(look.secondaryText))
            if let lastTime = row.lastTime {
                Text(lastTime).scaledFont(13).foregroundStyle(Color(look.secondaryText))
            }
        }
        .accessibilityLabel(row.spoken)
        .accessibilityIdentifier(AccessibilityID.allExercisesRow(row.exerciseID.rawValue))
    }

    /// Hasta el nombre, a la derecha de la miniatura.
    static func separatorInset(_ look: Look) -> CGFloat { ExerciseLinkRow<EmptyView>.separatorInset(look) }
}
