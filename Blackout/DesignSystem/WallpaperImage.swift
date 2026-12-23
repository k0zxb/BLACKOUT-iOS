import SwiftUI

/// A wallpaper cropped to fill whatever frame it is given. `maxPixel` is the long side in pixels.
struct WallpaperImage: View {
    let wallpaper: Wallpaper
    var maxPixel: CGFloat = 700

    /// Remembers which wallpaper it belongs to, so a reused view never shows the previous one.
    @State private var loaded: (id: String, image: UIImage?)? = nil

    var body: some View {
        Color.black
            .overlay {
                if let loaded, loaded.id == wallpaper.id {
                    content(loaded.image)
                }
            }
            .clipped()
            .accessibilityElement()
            .accessibilityLabel(wallpaper.name)
            .accessibilityAddTraits(.isImage)
            .task(id: "\(wallpaper.id)@\(maxPixel)") {
                let image = await WallpaperFiles.thumbnail(for: wallpaper, maxPixel: maxPixel)
                if !Task.isCancelled { loaded = (id: wallpaper.id, image: image) }
            }
    }

    @ViewBuilder
    private func content(_ image: UIImage?) -> some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                // `clipped` doesn't clip touches; the cropped overflow must not cover neighbours.
                .allowsHitTesting(false)
        } else {
            Image(systemName: "photo")
                .font(.system(.title3, weight: .light))
                .foregroundStyle(BK.secondary)
        }
    }
}
