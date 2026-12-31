import Domain
import Presentation
import SwiftUI

/// La miniatura de un ejercicio: un círculo con el trozo del cuerpo de su grupo, resaltado en el
/// color del día. Es un adorno: el nombre va siempre al lado, y VoiceOver no la lee.
struct ExerciseThumbnail: View {
    @Environment(\.look) private var look
    let group: MuscleGroup?
    let day: RoutineTint?
    /// Otro tamaño que el del aspecto (en una cabecera).
    var side: CGFloat?

    var body: some View {
        let side = side ?? CGFloat(look.thumbnailSide)
        BodyDrawing(side: BodyMap.side(for: group), crop: BodyMap.crop(for: group), levels: levels,
                    tones: look.figure(day, in: .content))
            .frame(width: side, height: side)
            .background(Color(look.surface2))
            .clipShape(.circle)
            .accessibilityHidden(true)
    }

    private var levels: [MuscleGroup: Double] {
        guard let group else { return [:] }
        return [group: 1]
    }
}
