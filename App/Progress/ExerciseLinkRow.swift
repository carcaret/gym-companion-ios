import Domain
import Presentation
import SwiftUI
import ViewModels

/// La fila de un ejercicio que abre su ficha, en Progreso y en Todos los ejercicios: la miniatura, el
/// nombre con su detalle debajo y, si lo hay, un dato a la derecha. Los márgenes van dentro del enlace:
/// se toca la fila entera.
struct ExerciseLinkRow<Detail: View>: View {
    @Environment(\.look) private var look
    let route: AppRoute
    let name: String
    let group: MuscleGroup?
    let day: RoutineTint?
    var value: String?
    /// En gris: aún no hay nada que mirar.
    var isMuted = false
    @ViewBuilder let detail: Detail

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: 11) {
                ExerciseThumbnail(group: group, day: day)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).scaledFont(16, .semibold).foregroundStyle(Color(isMuted ? look.secondaryText : look.text))
                    detail
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let value {
                    Text(value)
                        .scaledNumber(15, .semibold)
                        .foregroundStyle(Color(isMuted ? look.secondaryText : look.color(day)))
                        .fixedSize()
                }
            }
            .padding(.vertical, 9)
            .padding(.horizontal, 16)
            .frame(minHeight: 62)
            .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
    }

    /// Hasta dónde se sangra la línea que separa dos filas.
    static func separatorInset(_ look: Look) -> CGFloat { 16 + CGFloat(look.thumbnailSide) + 11 }
}
