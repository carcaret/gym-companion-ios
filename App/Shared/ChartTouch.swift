import SwiftUI
import UIKit

/// Lo que hace el dedo en una gráfica. `Value` es el punto o la barra que tiene debajo; `nil`, ninguno.
enum ChartTouch<Value> {
    case tap(Value?)
    case drag(Value?)
    /// Se levanta el dedo después de arrastrar.
    case end
}

extension View {
    /// Tocar y arrastrar en una gráfica (decisión del usuario, 2026-12-28). Arrastrar de lado recorre los
    /// puntos; hacia arriba o abajo, desplaza la pantalla como siempre.
    func onChartTouch<Value>(value: @escaping (CGPoint) -> Value?, perform: @escaping (ChartTouch<Value>) -> Void) -> some View {
        onTapGesture { perform(.tap(value($0))) }
            .gesture(SidewaysPan(onChange: { perform(.drag(value($0))) }, onEnd: { perform(.end) }))
    }
}

/// Arrastrar de lado. Es de UIKit porque con `DragGesture` ganaba volver deslizando, que en iOS 26 empieza en
/// cualquier sitio de la pantalla, o se dejaba de poder desplazar: los demás gestos de arrastrar esperan a
/// este, que falla en cuanto el dedo no va de lado.
private struct SidewaysPan: UIGestureRecognizerRepresentable {
    let onChange: (CGPoint) -> Void
    let onEnd: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .began, .changed: onChange(context.converter.localLocation)
        case .ended, .cancelled, .failed: onEnd()
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let moved = pan.translation(in: pan.view)
            return abs(moved.x) > abs(moved.y)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer
        }
    }
}
