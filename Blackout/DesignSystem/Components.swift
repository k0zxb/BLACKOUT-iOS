import SwiftUI

// MARK: Surfaces

private struct CardModifier: ViewModifier {
    @Environment(Store.self) private var store
    let padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.data.surface.color, in: .rect(cornerRadius: BK.radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: BK.radius, style: .continuous).strokeBorder(BK.line, lineWidth: 1)
            }
    }
}

extension View {
    /// Standard bordered surface. Pass `padding: 0` for edge-to-edge content.
    func card(padding: CGFloat = 16) -> some View { modifier(CardModifier(padding: padding)) }

    /// Black screen background plus a dark navigation bar. Apply to every screen's root scroll view.
    func screenBackground() -> some View {
        background(BK.background.ignoresSafeArea())
            .toolbarBackground(BK.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

// MARK: Text

struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(.title3, weight: .semibold)).foregroundStyle(BK.primary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.bkBody).foregroundStyle(BK.secondary)
                    .frame(minHeight: 44)
            }
        }
    }
}

/// One line of a spec sheet: muted label left, value right.
struct SpecRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.bkBody).foregroundStyle(BK.secondary)
            Spacer(minLength: 16)
            Text(value).font(.bkLabel).foregroundStyle(BK.primary).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(.title, weight: .light)).foregroundStyle(BK.secondary)
            Text(title).font(.bkHeadline).foregroundStyle(BK.primary)
            Text(message).font(.bkBody).foregroundStyle(BK.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48).padding(.horizontal, 24)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Controls

/// Filled with the user's accent. One per screen.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(Store.self) private var store
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bkHeadline)
            .foregroundStyle(store.accent.contrastingInk)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(store.accent, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.35)
            .contentShape(.capsule)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bkHeadline)
            .foregroundStyle(BK.primary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(BK.raised, in: .capsule)
            .overlay { Capsule().strokeBorder(BK.line, lineWidth: 1) }
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.35)
            .contentShape(.capsule)
    }
}

/// Small selectable pill for filters.
struct Chip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.bkBody.weight(.medium))
                .foregroundStyle(isSelected ? Color.black : BK.primary)
                .padding(.horizontal, 16).frame(minHeight: 36)
                .background(isSelected ? Color.white : BK.raised, in: .capsule)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Preset swatches plus the system colour picker. Reads and writes "#RRGGBB".
struct HexPicker: View {
    static let presets = ["#FFFFFF", "#B8B8B8", "#5A5A5A", "#000000", "#FF3B30", "#FF9F0A", "#EDE8DF", "#30D158", "#0A84FF"]

    let title: String
    @Binding var hex: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ColorPicker(selection: Binding(get: { Color(hex: hex) }, set: { hex = $0.hexString }), supportsOpacity: false) {
                Text(title).font(.bkBody).foregroundStyle(BK.primary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(Self.presets, id: \.self) { preset in
                        Button { hex = preset } label: {
                            Circle().fill(Color(hex: preset))
                                .overlay { Circle().strokeBorder(BK.line, lineWidth: 1) }
                                .frame(width: 28, height: 28)
                                .padding(4)
                                .overlay { if hex == preset { Circle().strokeBorder(.white, lineWidth: 1.5) } }
                                .frame(width: 44, height: 44)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Color \(preset)")
                        .accessibilityAddTraits(hex == preset ? .isSelected : [])
                    }
                }
            }
        }
    }
}

// MARK: Data display

/// Segmented level meter, 0...1.
struct SegmentMeter: View {
    let fraction: Double
    var tint: Color = .white
    var segments = 24

    var body: some View {
        let lit = Int((min(max(fraction, 0), 1) * Double(segments)).rounded(.up))
        HStack(spacing: 3) {
            ForEach(0..<segments, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1).fill(index < lit ? tint : BK.line)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}

/// A Home Screen style icon tile.
struct IconTile: View {
    let symbol: String
    let style: IconStyle
    var size: CGFloat = 60

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        Image(systemName: symbol)
            .font(.system(size: size * style.scale, weight: style.weight.fontWeight))
            .foregroundStyle(Color(hex: style.foregroundHex))
            .frame(width: size, height: size)
            .background(Color(hex: style.backgroundHex), in: shape)
            .overlay { shape.strokeBorder(style.borderHex.map { Color(hex: $0) } ?? BK.line, lineWidth: max(size / 60, 0.5)) }
            .accessibilityHidden(true)
    }
}
