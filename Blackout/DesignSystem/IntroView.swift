import SwiftUI

/// First-run screen, shown over the tab bar until `hasSeenIntro` is set.
struct IntroView: View {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            // Scrolls only when the text is too tall, such as large Dynamic Type on a small iPhone.
            ViewThatFits(in: .vertical) {
                IntroContent()
                ScrollView { IntroContent() }
            }
            .frame(maxHeight: .infinity)
            Button("Get started") {
                store.haptic(.medium)
                withAnimation(reduceMotion ? nil : store.animation) {
                    store.update { $0.hasSeenIntro = true }
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("intro.continue")
            .padding(.horizontal, BK.margin).padding(.vertical, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BK.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .transition(.opacity)
    }
}

private struct IntroContent: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 28)
            IntroEclipse(size: 96)
            Wordmark(height: 20).padding(.top, 28).appear(1)
            Text("Wallpapers, icons and widgets for a darker, calmer iPhone.")
                .font(.system(.title2, weight: .semibold))
                .foregroundStyle(BK.primary)
                .padding(.top, 16)
                .appear(2)
            Spacer(minLength: BK.section)
            IntroRow(title: "Wallpapers", detail: "Save one to Photos, then set it in iOS Settings.").appear(3)
            IntroRow(title: "Icons", detail: "Style a set and add it yourself. The original icons stay.").appear(4)
            IntroRow(title: "Widgets", detail: "Design them here, then place them on your Home Screen.").appear(5)
        }
        .padding(.horizontal, BK.margin)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A black disc slides off the mark, up and right like the mark's own shape, as an eclipse ends.
private struct IntroEclipse: View {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    let size: CGFloat

    var body: some View {
        let moves = !reduceMotion && store.data.animationsEnabled
        let shift = hasAppeared || !moves ? size * 0.8 : 0
        BlackoutMark(size: size)
            .overlay {
                Circle().fill(BK.background)
                    .scaleEffect(1.04)
                    .animation(moves ? .easeInOut(duration: 1.2) : nil) { $0.offset(x: shift, y: -shift) }
            }
            .onAppear { hasAppeared = true }
    }
}

private struct IntroRow: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.bkHeadline).foregroundStyle(BK.primary)
            Text(detail).font(.bkBody).foregroundStyle(BK.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(BK.line).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}
