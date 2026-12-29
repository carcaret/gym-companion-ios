import Presentation
import SwiftUI
import ViewModels

/// La tarjeta del ejercicio: el nombre y su posición, el peso de hoy, una casilla por serie con las
/// reps de hoy, que se tocan para cambiarlas (`SeriesButtons`), y, debajo y en pequeño, las de la
/// última si es otra sesión con ese peso. Saltado, atenuado salvo el «Saltado». Con la muñeca bajada,
/// todo atenuado y sin la posición; «Última» se queda, porque es lo que toca hacer (decisión del
/// usuario, 2026-10-31).
///
/// Llena el alto que le den. Si no cabe (nombre de dos líneas con «Última», letra grande), se
/// aprieta; nunca se corta ni pierde nada. VoiceOver la lee en una frase: es la etiqueta de un botón,
/// que junta sus partes, y cada una dice lo suyo como se habla.
struct ExerciseCard: View {
    @Environment(\.look) private var look
    let exercise: WatchModel.Exercise
    let day: RoutineTint?
    let isDimmed: Bool

    private static let horizontalPadding: CGFloat = 12

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(.regular)
            content(.tight)
            content(.tight).dynamicTypeSize(...DynamicTypeSize.xLarge)
            content(.tight).dynamicTypeSize(...DynamicTypeSize.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(look.surface), in: .rect(cornerRadius: CGFloat(look.cardRadius), style: .continuous))
        .opacity(isDimmed ? WatchOpacity.wristDown : 1)
    }

    /// Lo que cambia al apretarse.
    private struct Density {
        let weight: CGFloat
        let reps: CGFloat
        let spacing: CGFloat
        let padding: CGFloat

        static let regular = Density(weight: 30, reps: 18, spacing: 5, padding: 10)
        static let tight = Density(weight: 23, reps: 16, spacing: 2, padding: 8)
    }

    private func content(_ density: Density) -> some View {
        VStack(alignment: .leading, spacing: density.spacing) {
            title
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(exercise.weight)
                    .scaledNumber(density.weight)
                    .foregroundStyle(Color(look.color(day)))
                    .layoutPriority(1)
                    .opacity(detailOpacity)
                // Sin apagar: es lo que explica por qué lo demás sí lo está.
                if let status = exercise.status {
                    note(status).foregroundStyle(Color(look.error))
                } else if let firstTime = exercise.firstTime {
                    note(firstTime).foregroundStyle(Color(look.secondaryText))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            series(density)
                .opacity(detailOpacity)
            if let reps = exercise.lastReps {
                last(reps)
                    .opacity(detailOpacity)
            }
        }
        .padding(.vertical, density.padding)
        .padding(.horizontal, Self.horizontalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var detailOpacity: Double { exercise.isSkipped ? WatchOpacity.skipped : 1 }

    private var title: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            // Todo el ancho hasta la posición: con un `Spacer` en medio, el nombre saltaba de
            // línea antes de hacerle falta («Press Inclinado | en Máquina»).
            Text(exercise.name)
                .font(.headline)
                .foregroundStyle(Color(look.text))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !isDimmed {
                Text(exercise.position)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Color(look.secondaryText))
                    .accessibilityLabel(exercise.spokenPosition)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.footnote.weight(.semibold))
    }

    private func series(_ density: Density) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(exercise.seriesReps.enumerated()), id: \.offset) { _, reps in
                Text(reps)
                    .scaledNumber(density.reps)
                    .foregroundStyle(Color(look.text))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.vertical, 2)
                    .frame(maxWidth: .infinity)
                    // Concéntricas con la tarjeta.
                    .background(Color(look.surface2),
                                in: .rect(cornerRadius: CGFloat(look.cardRadius) - Self.horizontalPadding, style: .continuous))
            }
        }
        .anchorPreference(key: SeriesRowKey.self, value: .bounds) { $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(exercise.spokenReps)
    }

    private func last(_ reps: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(WatchText.last)
                .foregroundStyle(Color(look.secondaryText))
            Text(reps)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Color(look.text))
                .accessibilityLabel(exercise.spokenLastReps ?? reps)
        }
        .font(.footnote)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}
