import SwiftUI

/// Wallpaper artwork cropped to the shape of an iPhone screen.
struct GalleryPhoneImage: View {
    let wallpaper: Wallpaper
    let maxPixel: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BK.smallRadius, style: .continuous)
        Color.black
            .aspectRatio(9 / 19.5, contentMode: .fit)
            .overlay { WallpaperImage(wallpaper: wallpaper, maxPixel: maxPixel) }
            .clipShape(shape)
            .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
            .contentShape(shape)
    }
}

/// Up to five wallpapers side by side above a title. Used for the OLED collection and the user's own.
struct WallpaperStripCard: View {
    let title: String
    let detail: String
    let wallpapers: [Wallpaper]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !wallpapers.isEmpty { strips }
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.bkHeadline).foregroundStyle(BK.primary)
                    Text(detail).font(.bkBody).foregroundStyle(BK.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").font(.bkBody).foregroundStyle(BK.secondary)
            }
            .padding(16)
        }
        .card(padding: 0)
        .clipShape(.rect(cornerRadius: BK.radius, style: .continuous))
        .contentShape(.rect)
    }

    private var strips: some View {
        HStack(spacing: 1) {
            ForEach(wallpapers.prefix(5)) { wallpaper in
                Color.black
                    .overlay { WallpaperImage(wallpaper: wallpaper) }
                    .clipped()
            }
        }
        .frame(height: 132)
        .background(BK.line)
    }
}

/// The browsing grid with everything a cell can do. Shows `empty` when there is nothing to list.
struct WallpaperGrid: View {
    @Environment(Store.self) private var store
    let wallpapers: [Wallpaper]
    let empty: EmptyState
    /// Set when showing a user collection, which adds "Remove from collection".
    var collectionID: String?

    @State private var opened: Wallpaper? = nil
    @State private var collecting: Wallpaper? = nil
    @State private var deleting: Wallpaper? = nil

    var body: some View {
        // Presentations sit outside the condition: unfavouriting the last favourite in the detail screen must not close it.
        VStack(spacing: 0) {
            if wallpapers.isEmpty { empty } else { grid }
        }
        .fullScreenCover(item: $opened) { WallpaperDetailView(wallpaper: $0) }
        .sheet(item: $collecting) { AddToCollectionSheet(wallpaper: $0) }
        .confirmationDialog("Delete this wallpaper?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { wallpaper in
            Button("Delete \(wallpaper.name)", role: .destructive) {
                store.deleteImportedWallpaper(wallpaper.id)
                store.haptic()
                store.notify("Wallpaper deleted")
            }
        } message: { _ in
            Text("It will be removed from BLACKOUT, including your favorites and collections. Your photo library is not affected.")
        }
    }

    private var grid: some View {
        let count = max(store.data.wallpaperColumns, 1)
        let columns = Array(repeating: GridItem(.flexible(), spacing: BK.gap, alignment: .top), count: count)
        return LazyVGrid(columns: columns, spacing: 20) {
            ForEach(wallpapers) { wallpaper in
                cell(wallpaper, maxPixel: 2000 / CGFloat(count))
            }
        }
        .motion(value: wallpapers)
    }

    private func cell(_ wallpaper: Wallpaper, maxPixel: CGFloat) -> some View {
        let isFavorite = store.data.favoriteWallpaperIDs.contains(wallpaper.id)
        return Button { opened = wallpaper } label: {
            VStack(alignment: .leading, spacing: 8) {
                GalleryPhoneImage(wallpaper: wallpaper, maxPixel: maxPixel)
                HStack(spacing: 6) {
                    Text(wallpaper.name).font(.bkBody).foregroundStyle(BK.primary).lineLimit(1)
                    Spacer(minLength: 0)
                    if isFavorite {
                        Image(systemName: "heart.fill").font(.caption).foregroundStyle(BK.primary)
                    }
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .contextMenu { menu(wallpaper, isFavorite: isFavorite) }
        .accessibilityLabel("\(wallpaper.name), \(wallpaper.category.title)\(isFavorite ? ", favorite" : "")")
        .accessibilityIdentifier("gallery.cell.\(wallpaper.id)")
    }

    @ViewBuilder
    private func menu(_ wallpaper: Wallpaper, isFavorite: Bool) -> some View {
        Button { store.toggleFavoriteWallpaper(wallpaper.id) } label: {
            Label(isFavorite ? "Remove from favorites" : "Add to favorites",
                  systemImage: isFavorite ? "heart.slash" : "heart")
        }
        Button { collecting = wallpaper } label: {
            Label("Add to collection", systemImage: "folder.badge.plus")
        }
        if let collectionID {
            Button {
                store.toggleWallpaper(wallpaper.id, inCollection: collectionID)
            } label: {
                Label("Remove from this collection", systemImage: "folder.badge.minus")
            }
        }
        if wallpaper.isImported {
            Button(role: .destructive) { deleting = wallpaper } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
