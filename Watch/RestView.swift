import Presentation
import SwiftUI
import ViewModels

/// El descanso en grande, en el centro de la pantalla. Cumplido, en el color del texto, para que se
/// note de un vistazo. VoiceOver lo dice en la fila que se toca, que es un botón (`WorkoutPage`).
struct RestCount: View {
    @Environment(\.look) private var look
    let time: WatchModel.Time
    let day: RoutineTint?
    let isDimmed: Bool

    var body: some View {
        Text(time.rest)
            .scaledNumber(62)
            .foregroundStyle(Color(time.restPhase == .overdue ? look.text : look.color(day)))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .opacity(isDimmed ? Theme.wristDownOpacity : 1)
            .accessibilityHidden(true)
    }
}

/// El ejercicio debajo del descanso: el nombre y «60 kg · 10·10·8». Si con letra grande no cabe, la
/// letra se queda en la que quepa.
struct RestingExercise: View {
    @Environment(\.look) private var look
    let exercise: WatchModel.Exercise
    let isDimmed: Bool

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            content.dynamicTypeSize(...DynamicTypeSize.xLarge)
            content.dynamicTypeSize(...DynamicTypeSize.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .opacity(isDimmed ? Theme.wristDownOpacity : 1)
    }

    private var content: some View {
        VStack(spacing: 1) {
            Text(exercise.name)
                .scaledFont(15, .semibold)
                .foregroundStyle(Color(look.text))
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text(exercise.summary)
                .scaledNumber(15, .semibold)
                .foregroundStyle(Color(look.secondaryText))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityLabel("\(exercise.weight), \(exercise.spokenReps)")
        }
        // Lejos del borde que se llena, que abajo se curva.
        .padding(.horizontal, 24)
    }
}

/// El borde de la pantalla, que se llena hasta cumplir el descanso. Avanza a pasos, uno por segundo:
/// una animación continua gastaría batería, y con la muñeca bajada no se anima nada.
struct RestRing: View {
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: Double
    let day: RoutineTint?
    let isDimmed: Bool

    private static let width: CGFloat = 6

    var body: some View {
        let color = Color(look.color(day))
        let edge = ScreenEdge(inset: Self.width / 2 + 1)
        ZStack {
            edge.stroke(color.opacity(0.22), lineWidth: Self.width)
            edge.trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: Self.width, lineCap: .round))
                .animation(isDimmed || reduceMotion ? nil : .snappy(duration: 0.3), value: progress)
        }
        .opacity(isDimmed ? Theme.wristDownOpacity : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// El contorno de la pantalla, desde el centro de arriba y en el sentido de las agujas
/// (`RoundedRectangle` empieza en un lado).
private struct ScreenEdge: Shape {
    let inset: CGFloat

    /// Casi las esquinas de la pantalla del Series 10 de 46 mm (54), no del aspecto: con las suyas, el
    /// borde pisaba el último número de la hora (captura del CI, 2026-12-27).
    private static let screenRadius: CGFloat = 50

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        let radius = min(Self.screenRadius - inset, rect.width / 2, rect.height / 2)
        let start = CGPoint(x: rect.midX, y: rect.minY)
        var path = Path()
        path.move(to: start)
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.minY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY), radius: radius)
        path.addLine(to: start)
        return path
    }
}
