import SwiftUI
import UIKit
import WidgetKit

enum AppTab: String, Codable, CaseIterable, Identifiable {
    case home, wallpapers, icons, widgets, themes

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .home: "circle.grid.2x2"
        case .wallpapers: "rectangle.portrait"
        case .icons: "app"
        case .widgets: "square.grid.2x2"
        case .themes: "circle.lefthalf.filled"
        }
    }
}

enum SurfaceStyle: String, Codable, CaseIterable, Identifiable {
    case charcoal, black

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var color: Color { self == .charcoal ? BK.surface : BK.background }
}

/// Everything BLACKOUT remembers between launches, except widget designs (see `WidgetDesign`).
struct AppData: Codable, Equatable {
    var activeThemeID = Theme.builtIn[0].id
    var accentHex = Theme.builtIn[0].accentHex
    var favoriteThemeIDs: Set<String> = []
    /// Most recent first, at most 6.
    var recentThemeIDs: [String] = []
    var customThemes: [Theme] = []

    var wallpaperID = Theme.builtIn[0].wallpaperID
    var favoriteWallpaperIDs: Set<String> = []
    var importedWallpapers: [Wallpaper] = []
    var wallpaperCollections: [WallpaperCollection] = []

    var iconPackID = Theme.builtIn[0].iconPackID
    var iconCollections: [IconCollection] = []

    var hapticsEnabled = true
    var animationsEnabled = true
    var surface = SurfaceStyle.charcoal
    var wallpaperColumns = 2
    var launchTab = AppTab.home
    var hasSeenIntro = false
}

/// Single source of truth. Read `store.data`; change it through `update` or an intent method.
@MainActor @Observable
final class Store {
    private(set) var data: AppData
    var selectedTab: AppTab
    /// Short confirmation shown over the whole app. Set with `notify`.
    private(set) var toast: String?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    private static let key = "app.data"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var loaded = AppData()
        if let saved = defaults.data(forKey: Self.key) {
            if let decoded = try? JSONDecoder().decode(AppData.self, from: saved) {
                loaded = decoded
            } else {
                // Never destroy data we failed to read.
                defaults.set(saved, forKey: Self.key + ".unreadable")
            }
        }
        data = loaded
        selectedTab = loaded.launchTab
    }

    func update(_ change: (inout AppData) -> Void) {
        // Work on a copy so `change` may read the store without an exclusivity violation.
        var copy = data
        change(&copy)
        data = copy
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        defaults.set(encoded, forKey: Self.key)
    }

    func binding<Value>(_ path: WritableKeyPath<AppData, Value>) -> Binding<Value> {
        Binding(get: { self.data[keyPath: path] },
                set: { value in self.update { $0[keyPath: path] = value } })
    }

    // MARK: Appearance and feedback

    /// The chosen accent, or white when that would disappear against the black interface.
    var accent: Color {
        let chosen = Color(hex: data.accentHex)
        return chosen.brightness < 0.15 ? .white : chosen
    }

    /// nil when the user turned animations off. Views also respect Reduce Motion through `.motion(_:value:)`.
    var animation: Animation? { data.animationsEnabled ? BK.spring : nil }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard data.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    func notify(_ message: String) {
        toast = message
        UIAccessibility.post(notification: .announcement, argument: message)
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { toast = nil }
        }
    }

    // MARK: Themes

    var allThemes: [Theme] { data.customThemes + Theme.builtIn }
    var activeTheme: Theme { theme(data.activeThemeID) ?? Theme.builtIn[0] }
    var recentThemes: [Theme] { data.recentThemeIDs.compactMap(theme) }
    func theme(_ id: String) -> Theme? { allThemes.first { $0.id == id } }

    /// Applies accent, wallpaper selection and icon set inside BLACKOUT and restyles the widgets.
    func apply(_ theme: Theme) {
        update {
            $0.activeThemeID = theme.id
            $0.accentHex = theme.accentHex
            $0.wallpaperID = wallpaper(theme.wallpaperID)?.id ?? Theme.builtIn[0].wallpaperID
            $0.iconPackID = theme.iconPackID
            $0.recentThemeIDs.removeAll { $0 == theme.id }
            $0.recentThemeIDs.insert(theme.id, at: 0)
            $0.recentThemeIDs = Array($0.recentThemeIDs.prefix(6))
        }
        for kind in WidgetKind.allCases {
            var design = WidgetDesign.load(kind)
            design.accentHex = theme.accentHex
            design.typeface = theme.typeface
            design.save()
        }
        WidgetCenter.shared.reloadAllTimelines()
        haptic(.medium)
    }

    func saveCustomTheme(_ theme: Theme) {
        var saved = theme
        saved.isCustom = true
        update {
            if let index = $0.customThemes.firstIndex(where: { $0.id == saved.id }) {
                $0.customThemes[index] = saved
            } else {
                $0.customThemes.insert(saved, at: 0)
            }
        }
        if data.activeThemeID == saved.id { apply(saved) }
    }

    func deleteCustomTheme(_ id: String) {
        update {
            $0.customThemes.removeAll { $0.id == id }
            $0.favoriteThemeIDs.remove(id)
            $0.recentThemeIDs.removeAll { $0 == id }
        }
        if data.activeThemeID == id { apply(Theme.builtIn[0]) }
    }

    func toggleFavoriteTheme(_ id: String) {
        update { $0.favoriteThemeIDs.formSymmetricDifference([id]) }
        haptic()
    }

    // MARK: Wallpapers

    var allWallpapers: [Wallpaper] { data.importedWallpapers + Wallpaper.bundled }
    var currentWallpaper: Wallpaper { wallpaper(data.wallpaperID) ?? Wallpaper.bundled[0] }
    func wallpaper(_ id: String) -> Wallpaper? { allWallpapers.first { $0.id == id } }

    func toggleFavoriteWallpaper(_ id: String) {
        update { $0.favoriteWallpaperIDs.formSymmetricDifference([id]) }
        haptic()
    }

    /// Validates and stores the picked image, then lists it first in the gallery.
    @discardableResult
    func importWallpaper(_ imageData: Data) async throws -> Wallpaper {
        let id = UUID().uuidString
        try await WallpaperFiles.save(imageData, id: id)
        let wallpaper = Wallpaper(id: id, name: "Import \(data.importedWallpapers.count + 1)", category: .imported)
        update { $0.importedWallpapers.insert(wallpaper, at: 0) }
        return wallpaper
    }

    func deleteImportedWallpaper(_ id: String) {
        WallpaperFiles.delete(id: id)
        update {
            $0.importedWallpapers.removeAll { $0.id == id }
            $0.favoriteWallpaperIDs.remove(id)
            for index in $0.wallpaperCollections.indices {
                $0.wallpaperCollections[index].wallpaperIDs.removeAll { $0 == id }
            }
            if $0.wallpaperID == id { $0.wallpaperID = Theme.builtIn[0].wallpaperID }
        }
    }

    // MARK: Icons

    /// The active icon set, whether it is a built-in pack or a user collection.
    var activeIconSet: IconCollection { iconSet(data.iconPackID) }

    func iconSet(_ id: String) -> IconCollection {
        if let custom = data.iconCollections.first(where: { $0.id == id }) { return custom }
        let pack = IconPack.all.first { $0.id == id } ?? IconPack.all[0]
        return IconCollection(id: pack.id, name: pack.name, style: pack.style)
    }

    func saveIconCollection(_ collection: IconCollection) {
        update {
            if let index = $0.iconCollections.firstIndex(where: { $0.id == collection.id }) {
                $0.iconCollections[index] = collection
            } else {
                $0.iconCollections.insert(collection, at: 0)
            }
        }
    }

    func deleteIconCollection(_ id: String) {
        update {
            $0.iconCollections.removeAll { $0.id == id }
            if $0.iconPackID == id { $0.iconPackID = IconPack.all[0].id }
        }
    }

    // MARK: Reset

    /// Restores preferences to defaults. Keeps everything the user made.
    func resetPreferences() {
        let defaults = AppData()
        update {
            $0.hapticsEnabled = defaults.hapticsEnabled
            $0.animationsEnabled = defaults.animationsEnabled
            $0.surface = defaults.surface
            $0.wallpaperColumns = defaults.wallpaperColumns
            $0.launchTab = defaults.launchTab
        }
    }

    /// Deletes everything: preferences, favourites, imports, collections, themes and widget designs.
    func eraseEverything() {
        data.importedWallpapers.forEach { WallpaperFiles.delete(id: $0.id) }
        WidgetDesign.removeAll()
        WidgetCenter.shared.reloadAllTimelines()
        defaults.removeObject(forKey: Self.key + ".unreadable")
        update { $0 = AppData(hasSeenIntro: true) }
    }
}
