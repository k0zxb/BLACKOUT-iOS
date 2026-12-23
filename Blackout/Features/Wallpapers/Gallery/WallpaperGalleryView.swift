import PhotosUI
import SwiftUI

enum GalleryRoute: Hashable {
    case oled, collections, collection(String)
}

private enum GalleryFilter: Hashable {
    case all, favorites, category(WallpaperCategory)

    var title: String {
        switch self {
        case .all: "All"
        case .favorites: "Favorites"
        case .category(let category): category.title
        }
    }
}

struct WallpaperGalleryView: View {
    @Environment(Store.self) private var store
    @State private var filter = GalleryFilter.all
    @State private var query = ""
    @State private var isPicking = false
    @State private var pickedItem: PhotosPickerItem? = nil
    @State private var isImporting = false
    @State private var importError: String? = nil

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Wallpapers")
                .searchable(text: $query, prompt: "Name or category")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { importButton } }
                .navigationDestination(for: GalleryRoute.self, destination: { destination($0) })
        }
        .photosPicker(isPresented: $isPicking, selection: $pickedItem, matching: .images)
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            // Cleared straight away so picking the same photo again counts as a change.
            pickedItem = nil
            Task { await importPhoto(item) }
        }
        .onChange(of: store.data.importedWallpapers.isEmpty) { _, isEmpty in
            if isEmpty, filter == .category(.imported) { filter = .all }
        }
        .alert("Import failed", isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } }),
               presenting: importError) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }

    // MARK: Content

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                chips
                VStack(spacing: BK.gap) {
                    if filter == .all, searchText.isEmpty { shelf }
                    WallpaperGrid(wallpapers: results, empty: emptyState)
                        .padding(.top, 8)
                }
                .padding(.horizontal, BK.margin)
            }
            .padding(.bottom, BK.section)
        }
        .scrollDismissesKeyboard(.immediately)
        .screenBackground()
    }

    private var chips: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(filters, id: \.self) { item in
                        Chip(title: item.title, isSelected: filter == item) {
                            filter = item
                            store.haptic()
                        }
                        .id(item)
                    }
                }
                .padding(.horizontal, BK.margin)
            }
            .onChange(of: filter) { _, selected in proxy.scrollTo(selected) }
        }
    }

    @ViewBuilder
    private var shelf: some View {
        NavigationLink(value: GalleryRoute.oled) {
            WallpaperStripCard(title: WallpaperCategory.oled.title,
                               detail: "Mostly pure black, for OLED screens",
                               wallpapers: Wallpaper.bundled.filter { $0.category == .oled })
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("OLED Black collection. Mostly pure black, for OLED screens")

        NavigationLink(value: GalleryRoute.collections) {
            HStack {
                Text("Your collections").font(.bkHeadline).foregroundStyle(BK.primary)
                Spacer()
                Text("\(store.data.wallpaperCollections.count)").font(.bkLabel).foregroundStyle(BK.secondary)
                Image(systemName: "chevron.right").font(.bkBody).foregroundStyle(BK.secondary).accessibilityHidden(true)
            }
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
    }

    @ViewBuilder
    private func destination(_ route: GalleryRoute) -> some View {
        switch route {
        case .oled: OLEDCollectionView()
        case .collections: WallpaperCollectionsView()
        case .collection(let id): WallpaperCollectionView(collectionID: id)
        }
    }

    // MARK: Filtering

    private var filters: [GalleryFilter] {
        [.all, .favorites] + WallpaperCategory.allCases
            .filter { $0 != .imported || !store.data.importedWallpapers.isEmpty }
            .map { GalleryFilter.category($0) }
    }

    private var searchText: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var results: [Wallpaper] {
        let text = searchText
        return store.allWallpapers.filter { wallpaper in
            let isInFilter: Bool = switch filter {
            case .all: true
            case .favorites: store.data.favoriteWallpaperIDs.contains(wallpaper.id)
            case .category(let category): wallpaper.category == category
            }
            return isInFilter && (text.isEmpty
                || wallpaper.name.localizedStandardContains(text)
                || wallpaper.category.title.localizedStandardContains(text))
        }
    }

    private var emptyState: EmptyState {
        if searchText.isEmpty {
            return EmptyState(symbol: "heart", title: "No favorites yet",
                              message: "Touch and hold a wallpaper to add it to your favorites.")
        }
        let place = filter == .all ? "" : " in \(filter.title)"
        return EmptyState(symbol: "magnifyingglass", title: "No results",
                          message: "Nothing matches “\(searchText)”\(place).")
    }

    // MARK: Import

    private var importButton: some View {
        Button { isPicking = true } label: {
            if isImporting { ProgressView() } else { Text("Import") }
        }
        .disabled(isImporting)
        .accessibilityLabel(isImporting ? "Importing photo" : "Import from Photos")
    }

    private func importPhoto(_ item: PhotosPickerItem) async {
        isImporting = true
        defer { isImporting = false }
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            importError = "The photo couldn't be loaded. If it is stored in iCloud, check your connection and try again."
            return
        }
        do {
            try await store.importWallpaper(data)
            query = ""
            filter = .category(.imported)
            store.haptic()
            store.notify("Wallpaper imported")
        } catch {
            importError = error.localizedDescription
        }
    }
}

private struct OLEDCollectionView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("On an OLED screen, pure black pixels are switched off. These wallpapers are mostly black, so they blend into the edge of the display.")
                    .font(.bkBody).foregroundStyle(BK.secondary)
                WallpaperGrid(wallpapers: Wallpaper.bundled.filter { $0.category == .oled },
                              empty: EmptyState(symbol: "rectangle.portrait", title: "No wallpapers", message: ""))
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 8).padding(.bottom, BK.section)
        }
        .navigationTitle(WallpaperCategory.oled.title)
        .screenBackground()
    }
}
