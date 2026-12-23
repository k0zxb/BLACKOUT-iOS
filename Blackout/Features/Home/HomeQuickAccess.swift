import SwiftUI

/// Four ways into the other tabs, each drawn from what the user has set up now.
struct HomeQuickAccess: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack(alignment: .top, spacing: 16) {
                tabButton(.icons) { HomeIconsCard() }
                tabButton(.widgets) { HomeWidgetTile() }
                    .containerRelativeFrame(.horizontal) { width, _ in width * 0.38 }
            }
            tabButton(.wallpapers) { HomeWallpaperSlices() }
            tabButton(.themes) { HomeThemesRow() }
        }
        .padding(.horizontal, BK.margin)
    }

    private func tabButton<Content: View>(_ tab: AppTab, @ViewBuilder label: () -> Content) -> some View {
        Button {
            store.haptic()
            store.selectedTab = tab
        } label: {
            label().contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
    }
}

private struct HomeCaption: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.bkHeadline).foregroundStyle(BK.primary)
            Text(value).font(.bkBody).foregroundStyle(BK.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct HomeIconsCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let iconSet = store.activeIconSet
        VStack(alignment: .leading, spacing: 16) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay { GeometryReader { grid(iconSet, side: max(($0.size.width - 20) / 3, 1)) } }
            HomeCaption(title: "Icons", value: iconSet.name)
        }
        .card()
    }

    private func grid(_ iconSet: IconCollection, side: CGFloat) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: 10), count: 3), spacing: 10) {
            ForEach(IconApp.all.prefix(9)) { app in
                let icon = iconSet.resolved(app)
                IconTile(symbol: icon.symbol, style: icon.style, size: side)
            }
        }
    }
}

private struct HomeWidgetTile: View {
    @Environment(DeviceMonitor.self) private var device
    @State private var design = WidgetDesign.load(.clock)

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: 12) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    TimelineView(.everyMinute) { context in
                        WidgetFace(design: design, date: context.date,
                                   batteryLevel: device.batteryLevel, isCharging: device.isCharging)
                    }
                }
                .background(Color(hex: design.backgroundHex))
                .clipShape(shape)
                .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
                .accessibilityHidden(true)
            HomeCaption(title: "Widgets", value: "\(design.typeface.title) clock")
        }
        // Designs live in UserDefaults, so pick up edits made on other screens.
        .onAppear { design = .load(.clock) }
    }
}

private struct HomeWallpaperSlices: View {
    @Environment(Store.self) private var store

    /// One wallpaper from each category that has any.
    private var slices: [Wallpaper] {
        WallpaperCategory.allCases.compactMap { category in
            store.allWallpapers.last { $0.category == category }
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BK.smallRadius, style: .continuous)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 2) {
                ForEach(slices) { wallpaper in
                    Color.clear
                        .overlay { WallpaperImage(wallpaper: wallpaper, maxPixel: 500) }
                        .clipped()
                }
            }
            .frame(height: 132)
            .clipShape(shape)
            .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
            .accessibilityHidden(true)
            HomeCaption(title: "Wallpapers", value: "\(store.allWallpapers.count) to choose from")
        }
    }
}

private struct HomeThemesRow: View {
    @Environment(Store.self) private var store

    var body: some View {
        HStack(spacing: 16) {
            Text("\(store.allThemes.count)")
                .font(.bkReadout)
                .foregroundStyle(BK.primary)
            HomeCaption(title: "Themes", value: "\(store.activeTheme.name) is active")
            HStack(spacing: -8) {
                ForEach(store.allThemes.prefix(6)) { theme in
                    Circle().fill(Color(hex: theme.accentHex))
                        .overlay { Circle().strokeBorder(BK.background, lineWidth: 2) }
                        .frame(width: 24, height: 24)
                }
            }
            .accessibilityHidden(true)
        }
        .padding(.vertical, 16)
        .overlay(alignment: .top) { Rectangle().fill(BK.line).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(BK.line).frame(height: 1) }
    }
}
