import Charts
import Domain
import Presentation
import SwiftUI
import ViewModels

/// Una fila de grupo (`.stats-group-bar-row`): el nombre, la barra y las series por semana; al
/// tocarla, sus ejercicios con las series y sesiones de toda la ventana.
struct GroupBarRow: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    let group: ProgressModel.GroupRow
    let scale: Double
    let band: ClosedRange<Int>
    let toggle: () -> Void
    /// El nombre y las series, con su ancho fijo, crecen con la letra (Dynamic Type). El del nombre
    /// cabe «Femoral y glúteo» en una línea; en el de las series, «13,8» (con 32 se partía en dos: foto del
    /// iPhone, 2026-12-28).
    @ScaledMetric(relativeTo: .footnote) private var nameWidth: CGFloat = 104
    @ScaledMetric(relativeTo: .footnote) private var totalWidth: CGFloat = 40

    var body: some View {
        CardDisclosure(isExpanded: group.isOpen, chevronSize: 11, identifier: AccessibilityID.statsGroup(group.name),
                       headerPadding: EdgeInsets(top: 13, leading: 16, bottom: 13, trailing: 16), toggle: toggle) {
            // Con la letra de accesibilidad, a los lados del nombre y del número no cabe la barra.
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        name
                        Spacer()
                        total
                    }
                    bar
                }
            } else {
                HStack(spacing: 10) {
                    name.frame(width: nameWidth, alignment: .leading)
                    bar
                    total.frame(width: totalWidth, alignment: .trailing)
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) { Spacer(); Text(ProgressText.setsHeader); Text(ProgressText.sessionsHeader) }.sectionLabelStyle()
                ForEach(Array(group.exercises.enumerated()), id: \.offset) { _, exercise in
                    detailRow(exercise.name, exercise.value)
                }
                if !group.indirect.isEmpty {
                    Text(ProgressText.indirect).sectionLabelStyle().padding(.top, 8)
                    ForEach(Array(group.indirect.enumerated()), id: \.offset) { _, exercise in
                        detailRow(exercise.name, exercise.value)
                    }
                }
            }
            // Alineado con la barra: el nombre, con su ancho que crece con la letra, y su hueco.
            .padding(.leading, typeSize.isAccessibilitySize ? 0 : nameWidth + 10)
            .padding(.horizontal, 16)
            .padding(.bottom, 13)
        }
    }

    private var name: some View {
        Text(group.name).scaledFont(13).foregroundStyle(Color(look.text))
    }

    private var bar: some View {
        GroupBar(group: group, scale: scale, band: band)
    }

    private var total: some View {
        Text(group.perWeek).scaledNumber(14, .semibold).foregroundStyle(Color(look.text)).lineLimit(1).fixedSize()
    }

    private func detailRow(_ name: String, _ value: String) -> some View {
        HStack(spacing: 10) {
            Text(name).lineLimit(1)
            Spacer()
            Text(value).monospacedDigit()
        }
        .scaledFont(13)
        .foregroundStyle(Color(look.secondaryText))
    }
}

/// La barra de series por semana de un grupo, en Swift Charts y en la escala común: las directas y las
/// indirectas seguidas, la franja de referencia detrás y sus límites encima, para que una barra
/// larga no los tape.
struct GroupBar: View {
    @Environment(\.look) private var look
    let group: ProgressModel.GroupRow
    let scale: Double
    let band: ClosedRange<Int>
    private static let height: CGFloat = 12

    var body: some View {
        let tones = look.groupBar
        let direct = min(group.directPerWeek, scale)
        let total = min(group.directPerWeek + group.indirectPerWeek, scale)
        Chart {
            RectangleMark(xStart: .value("Series", Double(band.lowerBound)), xEnd: .value("Series", Double(band.upperBound)),
                          y: .value("Grupo", group.name), height: .ratio(1))
                .foregroundStyle(Color(tones.band))
            // Las indirectas, con el extremo redondeado, debajo de las directas: la unión queda
            // recta y el extremo de la barra entera, redondo.
            if total > direct {
                BarMark(xStart: .value("Series", 0.0), xEnd: .value("Series", total), y: .value("Grupo", group.name), height: .ratio(1))
                    .foregroundStyle(Color(tones.indirect))
                    .cornerRadius(Self.height / 2)
            }
            BarMark(xStart: .value("Series", 0.0), xEnd: .value("Series", direct), y: .value("Grupo", group.name), height: .ratio(1))
                .foregroundStyle(Color(tones.direct))
                .cornerRadius(total > direct ? 0 : Self.height / 2)
            ForEach([band.lowerBound, band.upperBound], id: \.self) { limit in
                RuleMark(x: .value("Series", Double(limit)))
                    .foregroundStyle(Color(tones.limit))
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
        }
        .chartXScale(domain: 0...scale, range: .plotDimension(padding: 0))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .chartPlotStyle { $0.background(Color(tones.track)).clipShape(.capsule) }
        .frame(height: Self.height)
        .accessibilityHidden(true)  // el total va al lado, en texto
    }
}
