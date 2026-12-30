import Domain
import Presentation
import SwiftUI

/// La rueda de `RepsDialView`, a mano: la de watchOS lleva el borde verde del sistema, no deja asomar los
/// números de al lado y, con el mayor arriba, resta al girar la corona hacia arriba (2026-12-29). La corona hacia
/// arriba suma, y con el dedo se arrastra desde cualquier punto a lo ancho, no solo encima de la rueda.
struct RepsWheelView: View {
    @Environment(\.look) private var look
    @FocusState private var isFocused: Bool
    @State private var position: Double
    @State private var dragStart: RepsWheel?
    let reps: Int
    let tint: Color
    let onChange: (Int) -> Void

    private static let width: CGFloat = 88
    private static let cornerRadius: CGFloat = 22

    init(reps: Int, tint: Color, onChange: @escaping (Int) -> Void) {
        self.reps = reps
        self.tint = tint
        self.onChange = onChange
        _position = State(initialValue: Double(reps))
    }

    private var wheel: RepsWheel { RepsWheel(position: position) }

    var body: some View {
        numbers
            .frame(width: Self.width)
            .frame(maxHeight: .infinity)
            .background(Color(look.surface), in: shape)
            .clipShape(shape)
            .overlay { shape.strokeBorder(tint, lineWidth: 2) }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
            .gesture(drag)
            .focusable()
            .focused($isFocused)
            .focusEffectDisabled()
            .digitalCrownRotation($position, from: Double(RepsDraft.range.lowerBound), through: Double(RepsDraft.range.upperBound),
                                  by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
            .onAppear { isFocused = true }
            .onChange(of: wheel.reps) { _, new in
                if new != reps { onChange(new) }
            }
            // Al pasar de serie.
            .onChange(of: reps) { _, new in
                if new != wheel.reps { position = Double(new) }
            }
            .accessibilityElement()
            .accessibilityLabel(WatchText.reps)
            .accessibilityValue("\(reps)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: position = RepsWheel(position: Double(reps + 1)).position
                case .decrement: position = RepsWheel(position: Double(reps - 1)).position
                @unknown default: break
                }
            }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous) }

    private var numbers: some View {
        ZStack {
            ForEach(wheel.visible, id: \.self) { number in
                Text("\(number)")
                    .scaledNumber(46)
                    .foregroundStyle(Color(number == wheel.reps ? look.text : look.secondaryText))
                    .scaleEffect(wheel.scale(of: number))
                    .offset(y: wheel.offset(of: number))
            }
        }
        .fixedSize()
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                let start = dragStart ?? wheel
                dragStart = start
                position = start.dragged(by: value.translation.height).position
            }
            .onEnded { _ in
                dragStart = nil
                withAnimation(.snappy) { position = wheel.settled.position }
            }
    }
}
