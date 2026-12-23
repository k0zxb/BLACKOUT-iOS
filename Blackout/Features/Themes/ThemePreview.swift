import SwiftUI

/// Phone mock-up of a theme. Takes its container's width; everything inside scales with it.
struct ThemePreview: View {
    @Environment(Store.self) private var store
    @Environment(\.displayScale) private var displayScale
    let theme: Theme

    var body: some View {
        GeometryReader { geometry in
            phone(geometry.size)
        }
        .aspectRatio(9 / 19.5, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(theme.name) theme preview")
        .accessibilityAddTraits(.isImage)
    }

    private func phone(_ size: CGSize) -> some View {
        let width = size.width
        let shape = RoundedRectangle(cornerRadius: width * 0.14, style: .continuous)
        return WallpaperImage(wallpaper: store.themeWallpaper(theme), maxPixel: max(size.height * displayScale, 1).rounded())
            .frame(width: width, height: size.height)
            .overlay(alignment: .top) {
                Text(verbatim: "9:41")
                    .font(.system(size: width * 0.25, weight: .light, design: theme.typeface.design))
                    .foregroundStyle(Color(hex: theme.accentHex))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.top, width * 0.24)
            }
            .overlay(alignment: .bottom) {
                icons(width).padding(.bottom, width * 0.1)
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(BK.line, lineWidth: max(width / 150, 1)) }
    }

    private func icons(_ width: CGFloat) -> some View {
        let set = store.iconSet(theme.iconPackID)
        return VStack(spacing: width * 0.06) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: width * 0.06) {
                    ForEach(IconApp.all.dropFirst(row * 4).prefix(4)) { app in
                        let icon = set.resolved(app)
                        IconTile(symbol: icon.symbol, style: icon.style, size: width * 0.16)
                    }
                }
            }
        }
    }
}

extension Store {
    /// The theme's wallpaper, or the same fallback `apply` uses when an import was deleted.
    func themeWallpaper(_ theme: Theme) -> Wallpaper {
        wallpaper(theme.wallpaperID) ?? wallpaper(Theme.builtIn[0].wallpaperID) ?? Wallpaper.bundled[0]
    }

    /// True while the theme is active and nothing it sets inside the app was changed since.
    func isApplied(_ theme: Theme) -> Bool {
        data.activeThemeID == theme.id
            && data.accentHex == theme.accentHex
            && data.wallpaperID == themeWallpaper(theme).id
            && activeIconSet.id == iconSet(theme.iconPackID).id
    }

    /// What BLACKOUT uses right now, as an unsaved, unnamed theme.
    var currentSetup: Theme {
        var setup = activeTheme.duplicate(named: "")
        setup.accentHex = data.accentHex
        setup.wallpaperID = currentWallpaper.id
        setup.iconPackID = activeIconSet.id
        setup.typeface = WidgetDesign.load(.clock).typeface
        return setup
    }
}

extension Theme {
    static let maxNameLength = 30

    func duplicate(named name: String) -> Theme {
        Theme(name: String(name.prefix(Self.maxNameLength)), detail: "Custom", accentHex: accentHex,
              wallpaperID: wallpaperID, iconPackID: iconPackID, typeface: typeface, isCustom: true)
    }
}
