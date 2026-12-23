import SwiftUI

/// The active theme: its name set large, a spec column, and the current wallpaper running off the right edge.
struct HomeHero: View {
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var openWallpaper: Wallpaper?

    var body: some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 24))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 20))

        VStack(alignment: .leading, spacing: 24) {
            HomeThemeTitle().padding(.trailing, BK.margin)
            layout {
                specs.padding(.trailing, stacked ? BK.margin : 0)
                wallpaper
            }
        }
        .padding(.leading, BK.margin)
    }

    private var specs: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeSpec(label: "Wallpaper", value: store.currentWallpaper.name)
            HomeSpec(label: "Icons", value: store.activeIconSet.name)
            HomeSpec(label: "Type", value: store.activeTheme.typeface.title)
            HomeSpec(label: "Accent", value: store.data.accentHex, swatch: store.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var wallpaper: some View {
        let current = store.currentWallpaper
        let shape = UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 28, style: .continuous)
        return Button {
            store.haptic()
            openWallpaper = current
        } label: {
            Color.clear
                .aspectRatio(9 / 16, contentMode: .fit)
                .overlay { WallpaperImage(wallpaper: current, maxPixel: 1400) }
                .clipShape(shape)
                .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .containerRelativeFrame(.horizontal) { width, _ in width * 0.6 }
        .accessibilityLabel("Current wallpaper, \(current.name)")
        .accessibilityHint("Opens the wallpaper")
    }
}

private struct HomeThemeTitle: View {
    @Environment(Store.self) private var store
    @ScaledMetric(relativeTo: .largeTitle) private var nameSize: CGFloat = 54

    var body: some View {
        let theme = store.activeTheme
        NavigationLink(value: theme) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Active theme").font(.bkBody).foregroundStyle(BK.secondary)
                Text(theme.name)
                    .font(.system(size: nameSize, weight: .semibold))
                    .tracking(-1.5)
                    .foregroundStyle(BK.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                HStack(spacing: 6) {
                    Text(theme.detail.isEmpty ? "View theme" : theme.detail)
                    Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
                }
                .font(.bkBody)
                .foregroundStyle(BK.secondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
    }
}

private struct HomeSpec: View {
    let label: String
    let value: String
    var swatch: Color?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Rectangle().fill(BK.line).frame(height: 1).padding(.bottom, 8)
            Text(label).font(.caption).foregroundStyle(BK.secondary)
            HStack(spacing: 6) {
                if let swatch {
                    Circle().fill(swatch)
                        .overlay { Circle().strokeBorder(BK.line, lineWidth: 1) }
                        .frame(width: 10, height: 10)
                }
                Text(value).font(.bkLabel).foregroundStyle(BK.primary).lineLimit(2)
            }
        }
        .padding(.bottom, 12)
        .accessibilityElement(children: .combine)
    }
}
