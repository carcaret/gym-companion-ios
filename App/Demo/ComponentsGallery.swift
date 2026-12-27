import Domain
import Presentation
import SwiftUI

/// Las piezas del rediseño (#130) en una pantalla de muestra, para sus capturas: solo sale con `-demo
/// -piezas`. El día se cambia con los chips de la cabecera.
struct ComponentsGallery: View {
    @Environment(\.look) private var look
    @State private var day: RoutineTint? = .day1

    private struct Option {
        let name: String
        let day: RoutineTint?
    }

    private static let days = [
        Option(name: "Día 1", day: .day1), Option(name: "Día 2", day: .day2), Option(name: "Día 3", day: .day3),
        Option(name: "Sin día", day: nil),
    ]
    /// Los que se eligen, la pierna entera de los datos antiguos y sin grupo.
    private static let groups: [MuscleGroup?] = MuscleGroup.all.map(Optional.some) + [.piernas, nil]
    /// Todos los grupos, cada uno con una opacidad.
    private static let levels: [MuscleGroup: Double] = [
        .pecho: 1, .hombros: 0.6, .biceps: 0.4, .core: 0.25, .cuadriceps: 0.8,
        .espalda: 1, .triceps: 0.4, .femoralGluteo: 0.6, .gemelos: 0.25,
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    VStack(spacing: 16) {
                        thumbnails
                        figures
                        buttons
                        bodies
                    }
                    .padding(.horizontal, 16)
                }
            }
            .background(Color(look.background))
            .navigationBarTitleDisplayMode(.inline)
        }
        // Lo mismo que pone `RootView`.
        .preferredColorScheme(.dark)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// Con un día, la grande de Entrenar; sin día, la de una fila, con volver.
    @ViewBuilder private var header: some View {
        if let day, let name = Self.days.first(where: { $0.day == day })?.name {
            DayHeader(name, overline: "Aspecto", subtitle: look.name, day: day, top: { chips }, trailing: {
                BodyFigure(side: .front, levels: [.pecho: 1], day: day, label: "Pecho")
                    .frame(height: 110)
            }, action: {
                Button {} label: { Text(verbatim: "Empezar").frame(maxWidth: .infinity) }
                    .buttonStyle(.dayPill(.primary, day))
            })
        } else {
            DayHeader("Sin día", subtitle: look.name, day: nil, size: .small, showsBack: true, top: { chips }, trailing: {
                Button {} label: { Text(verbatim: "Terminar") }
                    .buttonStyle(.dayPill(.small(isProminent: true), nil))
            })
        }
    }

    private var chips: some View {
        // Con letra grande no caben a lo ancho.
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(Self.days, id: \.name) { option in
                    Button { day = option.day } label: { Text(verbatim: option.name) }
                        .buttonStyle(.dayPill(.small(isProminent: option.day == day), day))
                        .accessibilityAddTraits(option.day == day ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private var thumbnails: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 62), alignment: .top)], spacing: 10) {
            ForEach(Self.groups, id: \.self) { group in
                VStack(spacing: 4) {
                    ExerciseThumbnail(group: group, day: day)
                    Text(verbatim: GroupText.name(group))
                        .scaledFont(11)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color(look.secondaryText))
                }
            }
        }
    }

    private var figures: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "62,5")
                .scaledNumber(46)
                .foregroundStyle(Color(look.text))
            Text(verbatim: "kg")
                .scaledFont(16)
                .foregroundStyle(Color(look.secondaryText))
            Spacer(minLength: 0)
            Text(verbatim: "+3 reps")
                .scaledNumber(17, .semibold)
                .foregroundStyle(Color(look.color(day)))
            Text(verbatim: "8")
                .scaledNumber(26)
                .foregroundStyle(Color(look.belowTarget))
        }
        .padding(16)
        .background(Color(look.surface), in: .rect(cornerRadius: CGFloat(look.cardRadius)))
    }

    private var buttons: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {} label: { Text(verbatim: "Principal").frame(maxWidth: .infinity) }
                    .buttonStyle(.dayPill(.primary, day))
                Button {} label: { Text(verbatim: "Secundario").frame(maxWidth: .infinity) }
                    .buttonStyle(.dayPill(.secondary, day))
            }
            HStack(spacing: 8) {
                Button {} label: { Text(verbatim: "Elegida") }
                    .buttonStyle(.dayPill(.small(isProminent: true), day))
                Button {} label: { Text(verbatim: "Sin elegir") }
                    .buttonStyle(.dayPill(.small(isProminent: false), day))
            }
        }
    }

    private var bodies: some View {
        HStack(spacing: 26) {
            BodyFigure(side: .front, levels: Self.levels, day: day, label: "De frente")
            BodyFigure(side: .back, levels: Self.levels, day: day, label: "De espaldas")
        }
        .frame(height: 218)
        .padding(.bottom, 16)
    }
}
