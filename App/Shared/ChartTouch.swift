import SwiftUI
import UIKit

extension View {
    /// Tocar y arrastrar en una gráfica (decisión del usuario, 2026-12-28): `perform` recibe el punto o la barra
    /// que hay debajo del dedo (`nil`, ninguno). Arrastrar de lado los recorre; hacia arriba o abajo, desplaza la
    /// pantalla como siempre.
    func onChartTouch<Value>(value: @escaping (CGPoint) -> Value?, perform: @escaping (Value?) -> Void) -> some View {
        onTapGesture { perform(value($0)) }
            .gesture(SidewaysPan { perform(value($0)) })
    }
}

/// Arrastrar de lado. Es de UIKit porque con `DragGesture` ganaba volver deslizando, que en iOS 26 empieza en
/// cualquier sitio de la pantalla, o se dejaba de poder desplazar: los demás gestos de arrastrar esperan a
/// este, que falla en cuanto el dedo no va de lado o si sale del borde izquierdo: desde ahí siempre se
/// vuelve, también a la altura de la gráfica.
private struct SidewaysPan: UIGestureRecognizerRepresentable {
    let onChange: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        guard [.began, .changed].contains(pan.state) else { return }
        onChange(context.converter.localLocation)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// Hasta dónde llega el borde, en puntos: las gráficas empiezan más adentro.
        private static let edge: CGFloat = 20

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let moved = pan.translation(in: pan.view)
            let start = pan.location(in: nil).x - moved.x
            return start > Self.edge && abs(moved.x) > abs(moved.y)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer
        }
    }
}
