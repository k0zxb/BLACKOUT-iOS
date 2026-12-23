import SwiftUI
import XCTest
@testable import Blackout

/// Built-in content, value types and image files.
@MainActor
final class ContentTests: XCTestCase {
    // MARK: Built-in content

    func testEveryBundledWallpaperHasAnImage() async {
        XCTAssertEqual(Set(Wallpaper.bundled.map(\.id)).count, Wallpaper.bundled.count)
        for wallpaper in Wallpaper.bundled {
            let image = await WallpaperFiles.thumbnail(for: wallpaper, maxPixel: 100)
            XCTAssertNotNil(image, "\(wallpaper.id).jpg is missing or unreadable")
        }
    }

    func testBuiltInReferencesResolve() {
        let wallpapers = Set(Wallpaper.bundled.map(\.id))
        let packs = Set(IconPack.all.map(\.id))
        for theme in Theme.builtIn {
            XCTAssertTrue(wallpapers.contains(theme.wallpaperID), theme.id)
            XCTAssertTrue(packs.contains(theme.iconPackID), theme.id)
        }
        XCTAssertTrue(wallpapers.isSuperset(of: Wallpaper.featuredIDs))
        XCTAssertEqual(Set(Theme.builtIn.map(\.id)).count, Theme.builtIn.count)
    }

    func testEverySymbolExists() {
        for app in IconApp.all {
            XCTAssertFalse(app.symbols.isEmpty, app.id)
            for symbol in app.symbols {
                XCTAssertNotNil(UIImage(systemName: symbol), symbol)
            }
        }
    }

    // MARK: Values

    func testColorHexRoundTrip() {
        for hex in ["#000000", "#FFFFFF", "#FF3B30", "#0A84FF", "#123456"] {
            XCTAssertEqual(Color(hex: hex).hexString, hex)
        }
        XCTAssertEqual(Color(hex: "ff9f0a").hexString, "#FF9F0A")
    }

    func testMalformedHexIsWhite() {
        for hex in ["", "#", "#FFF", "#GGGGGG", "#12345678", "red"] {
            XCTAssertEqual(Color(hex: hex).hexString, "#FFFFFF", hex)
        }
    }

    func testWidgetDesignRoundTrip() {
        let previous = WidgetKind.allCases.map(WidgetDesign.load)
        defer {
            WidgetDesign.removeAll()
            previous.filter { $0 != WidgetDesign(kind: $0.kind) }.forEach { $0.save() }
        }
        for kind in WidgetKind.allCases {
            let design = WidgetDesign(kind: kind, accentHex: "#FF3B30", backgroundHex: "#101010", typeface: .serif, text: kind.title)
            design.save()
            XCTAssertEqual(WidgetDesign.load(kind), design)
        }
        WidgetDesign.removeAll()
        XCTAssertEqual(WidgetDesign.load(.text), WidgetDesign(kind: .text))
    }

    func testStorageInfoClamps() {
        let normal = StorageInfo(total: 100, available: 25)
        XCTAssertEqual(normal.used, 75)
        XCTAssertEqual(normal.usedFraction, 0.75, accuracy: 0.0001)

        let overfull = StorageInfo(total: 100, available: 150)
        XCTAssertEqual(overfull.used, 0)
        XCTAssertEqual(overfull.usedFraction, 0)

        XCTAssertEqual(StorageInfo(total: 0, available: 0).usedFraction, 0)
    }

    // MARK: Files

    func testSaveRejectsGarbage() async {
        let id = UUID().uuidString
        for data in [Data(), Data("not an image".utf8)] {
            do {
                try await WallpaperFiles.save(data, id: id)
                XCTFail("Garbage was saved")
            } catch {
                XCTAssertNotNil((error as? LocalizedError)?.errorDescription)
            }
        }
        XCTAssertNil(WallpaperFiles.url(for: imported(id)))
    }

    func testSaveRejectsPathAsID() async {
        do {
            try await WallpaperFiles.save(TestImage.make(width: 10, height: 10).pngData()!, id: "../escape")
            XCTFail("A path was accepted as an id")
        } catch {}
    }

    func testSaveDownsamplesLargePNGToJPEG() async throws {
        let saved = try await saveAndReload(TestImage.make(width: 4000, height: 2000).pngData()!)
        XCTAssertEqual(saved.image.size.width, 3000)
        XCTAssertEqual(saved.image.size.height, 1500, accuracy: 1)
        XCTAssertEqual(Array(saved.data.prefix(2)), [0xFF, 0xD8])
    }

    func testSaveKeepsSmallImageSizeAndFixesOrientation() async throws {
        let sideways = UIImage(cgImage: TestImage.make(width: 80, height: 40).cgImage!, scale: 1, orientation: .right)
        let saved = try await saveAndReload(sideways.jpegData(compressionQuality: 1)!)
        XCTAssertEqual(saved.image.size, CGSize(width: 40, height: 80))
        XCTAssertEqual(saved.image.imageOrientation, .up)
    }

    func testSaveAcceptsHEIC() async throws {
        guard let heic = TestImage.make(width: 200, height: 100).heicData() else {
            throw XCTSkip("This machine can't encode HEIC")
        }
        let saved = try await saveAndReload(heic)
        XCTAssertEqual(saved.image.size, CGSize(width: 200, height: 100))
    }

    private func imported(_ id: String) -> Wallpaper { Wallpaper(id: id, name: "Test", category: .imported) }

    private func saveAndReload(_ input: Data) async throws -> (data: Data, image: UIImage) {
        let id = UUID().uuidString
        defer { WallpaperFiles.delete(id: id) }
        try await WallpaperFiles.save(input, id: id)
        let data = try XCTUnwrap(WallpaperFiles.data(for: imported(id)))
        return (data, try XCTUnwrap(UIImage(data: data)))
    }
}

@MainActor
enum TestImage {
    static func make(width: CGFloat, height: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.darkGray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }
}
