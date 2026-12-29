import Charts
import Domain
import Presentation
import SwiftUI
import ViewModels

/// Una fila de grupo (`.stats-group-bar-row`), que abre su pantalla (`AppRoute.group`): el nombre, la barra y
/// las series por semana.
struct GroupBarRow: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    let group: ProgressModel.GroupRow
    let scale: Double
    /// El mínimo de la franja de referencia.
    let reference: Int
    /// Si escribe el mínimo encima de su marca: basta con hacerlo en la primera fila.
    let showsReference: Bool
    /// El nombre y las series, con su ancho fijo, crecen con la letra (Dynamic Type). El del nombre
    /// cabe «Femoral y glúteo» en una línea; en el de las series, «13,8» (con 32 se partía en dos: foto del
    /// iPhone, 2026-12-28).
    @ScaledMetric(relativeTo: .callout) private var nameWidth: CGFloat = 132
    @ScaledMetric(relativeTo: .body) private var totalWidth: CGFloat = 42
    /// El sitio del mínimo, encima de la barra.
    @ScaledMetric(relativeTo: .caption) private var referenceHeight: CGFloat = 16

    /// Con letra grande, a los lados del nombre y del número no cabe la barra, y va debajo.
    private var isStacked: Bool { typeSize > .xLarge }

    var body: some View {
        NavigationLink(value: group.route) {
            HStack(spacing: 10) {
                content
                Image(systemName: "chevron.right")
                    .scaledFont(13, .semibold)
                    .foregroundStyle(Color(look.secondaryText))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(minHeight: 52)
            .padding(.top, showsReference && !isStacked ? referenceHeight : 0)
            .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .accessibilityLabel(group.spoken)
        .accessibilityIdentifier(AccessibilityID.statsGroup(group.name))
    }

    @ViewBuilder private var content: some View {
        if isStacked {
            VStack(alignment: .leading, spacing: showsReference ? referenceHeight + 6 : 6) {
                HStack(spacing: 10) {
                    name
                    Spacer(minLength: 0)
                    total
                }
                bar
            }
        } else {
            name.frame(width: nameWidth, alignment: .leading)
            bar
            total.frame(width: totalWidth, alignment: .trailing)
        }
    }

    private var name: some View {
        Text(group.name).scaledFont(16, .semibold).foregroundStyle(Color(look.text)).lineLimit(1)
    }

    private var bar: some View {
        GroupBar(group: group, scale: scale, reference: reference)
            .overlay {
                if showsReference {
                    GeometryReader { geometry in
                        Text(reference, format: .number)
                            .scaledFont(12)
                            .foregroundStyle(Color(look.secondaryText))
                            .fixedSize()
                            .position(x: geometry.size.width * CGFloat(Double(reference) / scale), y: -referenceHeight * 0.75)
                    }
                }
            }
    }

    private var total: some View {
        Text(group.perWeek)
            .scaledNumber(17, .semibold)
            .foregroundStyle(Color(look.setsPerWeek(isBelowReference: group.isBelowReference)))
            .lineLimit(1)
            .fixedSize()
    }
}

/// La barra de series por semana de un grupo, en Swift Charts y en la escala común: las directas y las
/// indirectas seguidas, y el mínimo de la franja de referencia encima, para que una barra larga no lo tape.
private struct GroupBar: View {
    @Environment(\.look) private var look
    let group: ProgressModel.GroupRow
    let scale: Double
    let reference: Int
    private static let height: CGFloat = 12

    var body: some View {
        let tones = look.groupBar
        let direct = min(group.directPerWeek, scale)
        let total = min(group.directPerWeek + group.indirectPerWeek, scale)
        Chart {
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
            RuleMark(x: .value("Series", Double(reference)))
                .foregroundStyle(Color(tones.limit))
                .lineStyle(StrokeStyle(lineWidth: 2))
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
