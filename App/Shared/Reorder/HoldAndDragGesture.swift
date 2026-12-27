import SwiftUI
import UIKit

/// Mantener pulsado y arrastrar, dentro de una `List`: el reconocedor de UIKit, que convive con los
/// botones de la fila pero no con desplazar ni deslizar (si gana uno, el otro no empieza). `onMove`
/// de SwiftUI no avisa de cuándo empieza el arrastre, solo al soltar.
struct HoldAndDragGesture: UIGestureRecognizerRepresentable {
    /// Donde no empieza: lo que ya hace algo al mantenerlo pulsado.
    let excluded: HoldAreas
    /// Las alturas, en la pantalla (`.global`).
    let began: (CGFloat) -> Void
    let moved: (CGFloat) -> Void
    let ended: () -> Void
    /// El sistema lo corta (una llamada).
    let cancelled: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private let excluded: HoldAreas

        init(excluded: HoldAreas) {
            self.excluded = excluded
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            !excluded.contains(touch.location(in: nil))
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator(excluded: excluded) }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.4
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let y = context.converter.location(in: .global).y
        switch recognizer.state {
        case .began: began(y)
        case .changed: moved(y)
        case .ended: ended()
        case .cancelled, .failed: cancelled()
        default: break
        }
    }
}
