import SwiftUI

/// Earlier themes, newest first. The active one is already the hero, so it is left out.
struct HomeRecentThemes: View {
    @Environment(Store.self) private var store

    var body: some View {
        let themes = store.recentThemes.filter { $0.id != store.activeTheme.id }
        if !themes.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Recently used").padding(.horizontal, BK.margin)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(themes) { link($0) }
                    }
                }
                .contentMargins(.horizontal, BK.margin, for: .scrollContent)
            }
            .appear(4)
        }
    }

    private func link(_ theme: Theme) -> some View {
        NavigationLink(value: theme) {
            VStack(alignment: .leading, spacing: 10) {
                ThemePreview(theme: theme).frame(width: 108)
                Text(theme.name).font(.bkBody).foregroundStyle(BK.primary).lineLimit(1)
            }
            .frame(width: 108)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(theme.name)
        .accessibilityHint("Opens the theme")
    }
}

struct HomeFeaturedWallpapers: View {
    @Environment(Store.self) private var store
    @Binding var openWallpaper: Wallpaper?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Featured wallpapers", actionTitle: "See all") {
                store.haptic()
                store.selectedTab = .wallpapers
            }
            .padding(.horizontal, BK.margin)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: BK.gap) {
                    ForEach(Wallpaper.featuredIDs.compactMap { store.wallpaper($0) }) { cell($0) }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .contentMargins(.horizontal, BK.margin, for: .scrollContent)
        }
    }

    /// The first wallpaper gets a wider crop to lead the rail.
    private func cell(_ wallpaper: Wallpaper) -> some View {
        let width: CGFloat = wallpaper.id == Wallpaper.featuredIDs.first ? 220 : 148
        let shape = RoundedRectangle(cornerRadius: BK.radius, style: .continuous)
        return Button {
            store.haptic()
            openWallpaper = wallpaper
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Color.clear
                    .frame(width: width, height: 264)
                    .overlay { WallpaperImage(wallpaper: wallpaper, maxPixel: 900) }
                    .clipShape(shape)
                    .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
                Text(wallpaper.name).font(.bkBody).foregroundStyle(BK.primary).lineLimit(1)
            }
            .frame(width: width, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(wallpaper.name) wallpaper")
        .accessibilityHint("Opens the wallpaper")
    }
}
