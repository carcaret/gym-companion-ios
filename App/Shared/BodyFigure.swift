import Domain
import Presentation
import SwiftUI

/// El cuerpo entero, de frente o de espaldas, con cada grupo resaltado a su opacidad (0–1).
struct BodyFigure: View {
    @Environment(\.look) private var look
    @Environment(\.lookPlace) private var place
    let side: BodySide
    let levels: [MuscleGroup: Double]
    let day: RoutineTint?
    /// Lo que dice VoiceOver: qué significa el dibujo lo sabe quien lo usa.
    let label: String

    var body: some View {
        BodyDrawing(side: side, crop: BodyMap.canvas, levels: levels, tones: look.figure(day, in: place))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isImage)
    }
}

/// El dibujo, entero o un recorte. Lo que cae fuera del recorte también se pinta: quien recorta pone
/// la forma (`ExerciseThumbnail`, un círculo).
struct BodyDrawing: View {
    let side: BodySide
    let crop: BodyMap.Frame
    let levels: [MuscleGroup: Double]
    let tones: FigureTones

    var body: some View {
        ZStack {
            BodyShape(drawing: .bodyHead, crop: crop).fill(Color(tones.silhouette))
            BodyShape(drawing: .mirrored(BodyMap.silhouette), crop: crop).fill(Color(tones.silhouette))
            ForEach(BodyMap.muscles(on: side), id: \.group) { muscle in
                BodyShape(drawing: .mirrored(muscle.outline), crop: crop).fill(color(of: muscle.group))
            }
        }
        .aspectRatio(CGFloat(crop.width / crop.height), contentMode: .fit)
    }

    private func color(of muscle: MuscleGroup) -> Color {
        guard let level = BodyMap.level(of: muscle, in: levels) else { return Color(tones.muscle) }
        return Color(Tone(tones.highlight, opacity: level))
    }
}

/// Un trazado del lienzo del cuerpo, a la escala en la que el recorte cabe entero y centrado.
private struct BodyShape: Shape {
    let drawing: Path
    let crop: BodyMap.Frame

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / CGFloat(crop.width), rect.height / CGFloat(crop.height))
        return drawing.applying(
            CGAffineTransform(translationX: rect.midX, y: rect.midY)
                .scaledBy(x: scale, y: scale)
                .translatedBy(x: -CGFloat(crop.x + crop.width / 2), y: -CGFloat(crop.y + crop.height / 2))
        )
    }
}

private extension Path {
    static var bodyHead: Path {
        Path(ellipseIn: CGRect(x: BodyMap.head.x, y: BodyMap.head.y, width: BodyMap.head.width, height: BodyMap.head.height))
    }

    /// La mitad derecha y su reflejo, en un solo trazado: en dos se vería la junta.
    static func mirrored(_ outline: Outline) -> Path {
        let half = Path(outline)
        var whole = half
        whole.addPath(half, transform: CGAffineTransform(scaleX: -1, y: 1))
        return whole
    }

    init(_ outline: Outline) {
        self.init()
        for command in outline.commands {
            switch command {
            case .move(let point): move(to: CGPoint(point))
            case .line(let point): addLine(to: CGPoint(point))
            case .curve(let point, let control1, let control2):
                addCurve(to: CGPoint(point), control1: CGPoint(control1), control2: CGPoint(control2))
            case .close: closeSubpath()
            }
        }
    }
}

private extension CGPoint {
    init(_ point: Outline.Point) {
        self.init(x: point.x, y: point.y)
    }
}
