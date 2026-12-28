import Domain
import Presentation
import SwiftUI
import ViewModels

/// La pestaña Progreso (#137): el mes, las series por semana de cada grupo (el cuerpo y las barras), los
/// ejercicios (estancados primero) y, al final, Todos los ejercicios, con el aspecto de las secciones de
/// lista de iOS 26 (decisión del usuario, 2026-10-27). Un `VStack` y no una `List`: no necesita sus
/// gestos, y en una `List` las filas que se abren no animan bien (la cabecera pasaba por encima del
/// contenido). Solo pinta `ProgressModel`.
struct ProgressScreen: View {
    @Environment(\.look) private var look
    let model: ProgressModel
    let month: MonthSummaryModel

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                MonthSummaryCard(model: month)
                if model.hasProgress {
                    groups
                    exercises
                } else {
                    // Sin nada que comparar: qué hacer, en vez de «Nada estancado · 0 progresando» y
                    // barras a cero (repaso de la HIG, 2026-10-28). Todos los ejercicios sigue debajo:
                    // por ahí se llega al catálogo.
                    ContentUnavailableView(ProgressText.emptyTitle, systemImage: "chart.line.uptrend.xyaxis",
                                           description: Text(ProgressText.emptyMessage))
                }
                allExercises
            }
            .padding(16)
        }
        .navigationTitle(ProgressText.title)
        // La ventana vale para las dos secciones: una vez, bajo el título.
        .navigationSubtitle(ProgressText.window(weeks: ProgressModel.weeks))
    }

    // MARK: - Series por semana

    private var groups: some View {
        let scale = model.scale
        return ListSection {
            if let description = model.bodyDescription {
                bodyFigures(description)
                ListSeparator(inset: 16)
            }
            ForEach(Array(model.groups.enumerated()), id: \.element.id) { index, group in
                if index > 0 { ListSeparator(inset: 16) }
                GroupBarRow(group: group, scale: scale, band: model.referenceBand) { model.toggleGroup(group.name) }
            }
        } header: {
            header(ProgressText.groupsTitle)
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) { legend }
                    VStack(alignment: .leading, spacing: 4) { legend }
                }
                if let notice = model.withoutGroupNotice {
                    Text(notice)
                }
            }
            .scaledFont(12)
            .foregroundStyle(Color(look.secondaryText))
        }
    }

    /// El cuerpo de frente y de espaldas, con más color cuanto más trabajo y en el color de las barras.
    /// Para VoiceOver es un solo dibujo, con una frase; el dato exacto de cada grupo está en su barra.
    private func bodyFigures(_ description: String) -> some View {
        let levels = model.bodyLevels
        return HStack(spacing: 26) {
            ForEach(BodySide.allCases, id: \.self) { side in
                BodyFigure(side: side, levels: levels, day: .day1, label: description)
            }
        }
        .frame(height: 218)
        .frame(maxWidth: .infinity)
        .padding(16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier(AccessibilityID.progressBody)
    }

    @ViewBuilder private var legend: some View {
        let tones = look.groupBar
        legendItem(ProgressText.direct, Tone(tones.direct))
        legendItem(ProgressText.indirect, tones.indirect)
        legendItem(ProgressText.referenceBand(model.referenceBand), tones.band, border: tones.limit)
    }

    private func legendItem(_ text: String, _ tone: Tone, border: Tone? = nil) -> some View {
        HStack(spacing: 5) {
            Circle().fill(Color(tone)).frame(width: 10, height: 10)
                .overlay {
                    if let border { Circle().strokeBorder(Color(border)) }
                }
            Text(text)
        }
    }

    // MARK: - Ejercicios

    /// Plegada enseña solo los estancados (`visibleRows`); desplegada, todos. La primera fila, con
    /// el resumen, es la que pliega y despliega.
    private var exercises: some View {
        ListSection {
            // Los márgenes de cada fila van dentro de su botón: se toca la fila entera.
            DisclosureHeader(isExpanded: model.isExpanded, identifier: AccessibilityID.statsExercises,
                             padding: EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16), minHeight: 48,
                             toggle: model.toggleExpanded) {
                Text(model.exercisesSubtitle).scaledFont(14).foregroundStyle(Color(look.secondaryText))
            }
            ForEach(model.visibleRows) { row in
                ListSeparator(inset: 16)
                ExerciseProgressRow(row: row)
            }
        } header: {
            header(ProgressText.exercisesTitle)
        }
    }

    // MARK: - Todos los ejercicios

    private var allExercises: some View {
        ListCard {
            NavigationLink(value: AppRoute.allExercises) {
                HStack(spacing: 8) {
                    Text(ProgressText.allExercises).scaledFont(16, .semibold).foregroundStyle(Color(look.text))
                    Spacer()
                    Text(model.trainedCount, format: .number).scaledNumber(15, .regular)
                    Image(systemName: "chevron.right").scaledFont(13, .semibold).accessibilityHidden(true)
                }
                .foregroundStyle(Color(look.secondaryText))
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .contentShape(.rect)
            }
            .buttonStyle(DimmedButtonStyle())
            .accessibilityIdentifier(AccessibilityID.allExercises)
        }
    }

    /// La cabecera de una sección. VoiceOver salta de una a otra con el rotor de encabezados.
    private func header(_ title: String) -> some View {
        Text(title).scaledFont(20, .bold).foregroundStyle(Color(look.text))
            .accessibilityAddTraits(.isHeader)
    }
}
