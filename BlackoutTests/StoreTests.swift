import XCTest
@testable import Blackout

@MainActor
final class StoreTests: XCTestCase {
    private var suite = ""
    private var defaults: UserDefaults!
    private var store: Store!
    private var savedDesigns: [WidgetDesign] = []

    override func setUp() async throws {
        suite = "BlackoutTests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        store = Store(defaults: defaults)
        // Applying a theme writes widget designs to the real shared storage.
        savedDesigns = WidgetKind.allCases.map(WidgetDesign.load)
        WidgetDesign.removeAll()
    }

    override func tearDown() async throws {
        // Files are shared with the real app, so remove whatever a failed test left behind.
        store.data.importedWallpapers.forEach { WallpaperFiles.delete(id: $0.id) }
        WidgetDesign.removeAll()
        savedDesigns.filter { $0 != WidgetDesign(kind: $0.kind) }.forEach { $0.save() }
        defaults.removePersistentDomain(forName: suite)
        store = nil
        defaults = nil
    }

    // MARK: Persistence

    func testChangesSurviveRelaunch() {
        store.update {
            $0.accentHex = "#0A84FF"
            $0.wallpaperColumns = 3
            $0.launchTab = .icons
            $0.surface = .black
            $0.favoriteWallpaperIDs = ["wp_orbit"]
        }
        store.saveCustomTheme(makeTheme("Mine"))
        store.saveIconCollection(IconCollection(name: "Set", style: IconStyle(borderHex: "#4A4A4A")))

        let relaunched = Store(defaults: defaults)

        XCTAssertEqual(relaunched.data, store.data)
        XCTAssertEqual(relaunched.data.accentHex, "#0A84FF")
        XCTAssertEqual(relaunched.selectedTab, .icons)
    }

    func testUnreadableDataIsBackedUp() {
        let garbage = Data("not json".utf8)
        defaults.set(garbage, forKey: "app.data")

        let store = Store(defaults: defaults)
        store.update { $0.wallpaperColumns = 3 }

        XCTAssertEqual(store.data.accentHex, AppData().accentHex)
        XCTAssertEqual(defaults.data(forKey: "app.data.unreadable"), garbage)
    }

    // MARK: Themes

    func testApplyThemeSetsAccentWallpaperIconsAndWidgets() {
        var design = WidgetDesign(kind: .text)
        design.text = "Keep me"
        design.save()
        let theme = Theme.builtIn[4]

        store.apply(theme)

        XCTAssertEqual(store.activeTheme, theme)
        XCTAssertEqual(store.data.accentHex, theme.accentHex)
        XCTAssertEqual(store.currentWallpaper.id, theme.wallpaperID)
        XCTAssertEqual(store.activeIconSet.id, theme.iconPackID)
        for kind in WidgetKind.allCases {
            XCTAssertEqual(WidgetDesign.load(kind).accentHex, theme.accentHex)
            XCTAssertEqual(WidgetDesign.load(kind).typeface, theme.typeface)
        }
        XCTAssertEqual(WidgetDesign.load(.text).text, "Keep me")
    }

    func testRecentThemesAreCappedWithoutDuplicates() {
        ["One", "Two"].forEach { store.saveCustomTheme(makeTheme($0)) }
        let themes = store.allThemes
        XCTAssertGreaterThan(themes.count, 6)

        themes.forEach { store.apply($0) }
        XCTAssertEqual(store.data.recentThemeIDs, Array(themes.map(\.id).reversed().prefix(6)))

        let older = themes[themes.count - 3]
        store.apply(older)
        XCTAssertEqual(store.data.recentThemeIDs.first, older.id)
        XCTAssertEqual(store.data.recentThemeIDs.count, 6)
        XCTAssertEqual(Set(store.data.recentThemeIDs).count, 6)
    }

    func testDeletingActiveCustomThemeFallsBack() {
        let theme = makeTheme("Mine")
        store.saveCustomTheme(theme)
        store.toggleFavoriteTheme(theme.id)
        store.apply(theme)
        XCTAssertEqual(store.data.activeThemeID, theme.id)

        store.deleteCustomTheme(theme.id)

        XCTAssertEqual(store.activeTheme, Theme.builtIn[0])
        XCTAssertEqual(store.data.accentHex, Theme.builtIn[0].accentHex)
        XCTAssertEqual(store.data.wallpaperID, Theme.builtIn[0].wallpaperID)
        XCTAssertTrue(store.data.customThemes.isEmpty)
        XCTAssertTrue(store.data.favoriteThemeIDs.isEmpty)
        XCTAssertFalse(store.data.recentThemeIDs.contains(theme.id))
    }

    // MARK: Imports

    func testDeletingImportCleansEveryReference() async throws {
        let wallpaper = try await store.importWallpaper(TestImage.make(width: 60, height: 120).pngData()!)
        XCTAssertNotNil(WallpaperFiles.data(for: wallpaper))
        let thumbnail = await WallpaperFiles.thumbnail(for: wallpaper, maxPixel: 40)
        XCTAssertEqual(thumbnail?.size, CGSize(width: 20, height: 40))
        store.toggleFavoriteWallpaper(wallpaper.id)
        store.update {
            $0.wallpaperID = wallpaper.id
            $0.wallpaperCollections = [WallpaperCollection(name: "Mix", wallpaperIDs: [wallpaper.id, "wp_void"])]
        }

        store.deleteImportedWallpaper(wallpaper.id)

        XCTAssertTrue(store.data.importedWallpapers.isEmpty)
        XCTAssertTrue(store.data.favoriteWallpaperIDs.isEmpty)
        XCTAssertEqual(store.data.wallpaperCollections.map(\.wallpaperIDs), [["wp_void"]])
        XCTAssertEqual(store.data.wallpaperID, Theme.builtIn[0].wallpaperID)
        XCTAssertNil(WallpaperFiles.url(for: wallpaper))
        let evicted = await WallpaperFiles.thumbnail(for: wallpaper, maxPixel: 40)
        XCTAssertNil(evicted)
    }

    func testFailedImportAddsNothing() async {
        do {
            try await store.importWallpaper(Data("not an image".utf8))
            XCTFail("Garbage was imported")
        } catch {
            XCTAssertTrue(store.data.importedWallpapers.isEmpty)
        }
    }

    // MARK: Reset

    func testResetKeepsUserContent() {
        store.saveCustomTheme(makeTheme("Mine"))
        store.saveIconCollection(IconCollection(name: "Set", style: IconStyle()))
        store.toggleFavoriteWallpaper("wp_orbit")
        store.update {
            $0.wallpaperCollections = [WallpaperCollection(name: "Mix", wallpaperIDs: ["wp_void"])]
            $0.accentHex = "#0A84FF"
            $0.hasSeenIntro = true
        }
        let expected = store.data
        store.update {
            $0.hapticsEnabled = false
            $0.animationsEnabled = false
            $0.surface = .black
            $0.wallpaperColumns = 3
            $0.launchTab = .themes
        }

        store.resetPreferences()

        XCTAssertEqual(store.data, expected)
    }

    func testEraseClearsEverything() async throws {
        let wallpaper = try await store.importWallpaper(TestImage.make(width: 40, height: 40).pngData()!)
        store.saveCustomTheme(makeTheme("Mine"))
        store.apply(Theme.builtIn[1])

        store.eraseEverything()

        XCTAssertEqual(store.data, AppData(hasSeenIntro: true))
        XCTAssertEqual(Store(defaults: defaults).data, store.data)
        XCTAssertNil(WallpaperFiles.url(for: wallpaper))
        XCTAssertEqual(WidgetDesign.load(.clock), WidgetDesign(kind: .clock))
    }

    private func makeTheme(_ name: String) -> Theme {
        Theme(name: name, detail: "Test", accentHex: "#123456", wallpaperID: "wp_void", iconPackID: "ink", typeface: .sans, isCustom: true)
    }
}
