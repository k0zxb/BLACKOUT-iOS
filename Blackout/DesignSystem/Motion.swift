import SwiftUI

extension View {
    /// Animates changes to `value`, or applies them at once when motion is off.
    func motion<Value: Equatable>(value: Value) -> some View { modifier(MotionModifier(value: value)) }

    /// One-time fade and rise when the view first appears. `index` staggers neighbours.
    func appear(_ index: Int = 0) -> some View { modifier(AppearModifier(index: index)) }
}

private struct MotionModifier<Value: Equatable>: ViewModifier {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Value

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : store.animation, value: value)
    }
}

private struct AppearModifier: ViewModifier {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    let index: Int

    func body(content: Content) -> some View {
        let animation = reduceMotion ? nil : store.animation
        let isVisible = hasAppeared || animation == nil
        // Capped so items far down a list don't wait their turn.
        let delay = Double(min(max(index, 0), 5)) * 0.04
        // Scoped to these two effects, so layout changes inside `content` are not animated.
        content
            .animation(animation?.delay(delay)) {
                $0.opacity(isVisible ? 1 : 0).offset(y: isVisible ? 0 : 10)
            }
            .onAppear { hasAppeared = true }
    }
}

/// For tappable cards and tiles: shrinks and dims while pressed. Only dims when motion is off.
struct PressableStyle: ButtonStyle {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let animation = reduceMotion ? nil : store.animation
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && animation != nil ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(animation, value: configuration.isPressed)
    }
}
