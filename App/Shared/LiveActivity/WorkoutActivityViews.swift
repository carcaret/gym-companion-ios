import AppIntents
import Presentation
import SwiftUI

// Las piezas de la actividad en vivo del entreno (#142). Las coloca la extensión (`Widgets/`) y, para las
// capturas, `LiveActivityGallery`. Los tiempos los pinta el sistema: la app no los actualiza cada segundo.
// `restIsOver`: ha pasado el descanso sin que la app, dormida, lo haya dicho.

/// La pantalla de bloqueo: el ejercicio, el tiempo, lo que lleva del descanso y el botón.
struct WorkoutActivityView: View {
    let content: WorkoutActivityContent
    let restIsOver: Bool

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ActivityExercise(content: content)
                ActivityTime(content: content, restIsOver: restIsOver).scaledNumber(40)
            }
            ActivityRest(content: content, restIsOver: restIsOver, button: .primary)
        }
        .padding(14)
        // Con letra más grande pasaría de los 160 pt de alto que da iOS, y la cortaría.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// Debajo de la cámara en la Dynamic Island ampliada; el día y el tiempo van a sus lados.
struct ExpandedActivityView: View {
    let content: WorkoutActivityContent
    let restIsOver: Bool

    var body: some View {
        VStack(spacing: 6) {
            ActivityExercise(content: content)
            ActivityRest(content: content, restIsOver: restIsOver, button: .small(isProminent: true))
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

/// «Día 1», en su color.
struct ActivityDay: View {
    @Environment(\.look) private var look
    let content: WorkoutActivityContent

    var body: some View {
        Text(content.title)
            .scaledFont(15, .semibold)
            .lineLimit(1)
            .foregroundStyle(Color(look.color(content.day)))
    }
}

/// El tiempo del descanso o, sin él, el del entreno. Vacío si no se sabe. La letra la pone quien lo coloca.
struct ActivityTime: View {
    @Environment(\.look) private var look
    let content: WorkoutActivityContent
    let restIsOver: Bool

    var body: some View {
        if let clock = content.clock(restIsOver: restIsOver) {
            // Un tiempo que cuenta solo ocupa todo el ancho que le den: se queda en el de sus cifras.
            Text(verbatim: "00:00").hidden().overlay(alignment: .trailing) {
                // Siempre en minutos y segundos, como en el resto de la app (`WatchText.duration`).
                Text(timerInterval: clock.interval, countsDown: false, showsHours: false)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(Color(look.color(content.day)))
            }
        }
    }
}

/// A la derecha en la Dynamic Island compacta: el tiempo o, si no se sabe, el símbolo.
struct CompactActivityTime: View {
    let content: WorkoutActivityContent
    let restIsOver: Bool

    var body: some View {
        if content.clock(restIsOver: restIsOver) == nil {
            ActivitySymbol(content: content)
        } else {
            ActivityTime(content: content, restIsOver: restIsOver).scaledNumber(15, .semibold)
        }
    }
}

/// Una pesa del color del día, en la Dynamic Island mínima, donde no cabe nada más.
struct ActivitySymbol: View {
    @Environment(\.look) private var look
    let content: WorkoutActivityContent

    var body: some View {
        Image(systemName: "dumbbell.fill")
            .foregroundStyle(Color(look.color(content.day)))
            .accessibilityLabel(content.title)
    }
}

/// El ejercicio en el que se está, con su peso y sus reps.
private struct ActivityExercise: View {
    @Environment(\.look) private var look
    let content: WorkoutActivityContent

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(content.heading)
                .scaledFont(17, .bold)
                .foregroundStyle(Color(look.text))
                .minimumScaleFactor(0.8)
            Text(content.detail)
                .scaledFont(14)
                .monospacedDigit()
                .foregroundStyle(Color(look.secondaryText))
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// La barra, que se llena al cumplirse el descanso, y el botón que lo empieza o lo termina.
private struct ActivityRest: View {
    @Environment(\.look) private var look
    let content: WorkoutActivityContent
    let restIsOver: Bool
    let button: DayPillButtonStyle.Kind

    var body: some View {
        VStack(spacing: 10) {
            bar
                .progressViewStyle(.linear)
                .tint(Color(look.color(content.day)))
                .accessibilityHidden(true)
            Button(intent: RestIntent(isResting: !content.isResting(restIsOver: restIsOver))) {
                Text(content.restAction(restIsOver: restIsOver)).frame(maxWidth: .infinity)
            }
            .buttonStyle(.dayPill(button, content.day))
        }
    }

    /// Sin descanso, vacía: así lo demás no cambia de sitio.
    @ViewBuilder private var bar: some View {
        if let fill = content.clock(restIsOver: restIsOver)?.fill {
            ProgressView(timerInterval: fill, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
        } else {
            ProgressView(value: 0.0)
        }
    }
}
