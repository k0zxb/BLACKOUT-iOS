import ImageIO
import UIKit
import UniformTypeIdentifiers

enum WallpaperFileError: LocalizedError {
    case unreadable, writeFailed

    var errorDescription: String? {
        switch self {
        case .unreadable: "This file isn't an image that can be opened."
        case .writeFailed: "The image couldn't be saved. Check your free storage and try again."
        }
    }
}

/// Image files behind `Wallpaper`: bundled ones ship in the app, imports live in Application Support.
enum WallpaperFiles {
    private static let importMaxPixel = 3000
    private static let importFolder = URL.applicationSupportDirectory
        .appending(path: "Wallpapers", directoryHint: .isDirectory)

    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 96 * 1024 * 1024
        return cache
    }()

    /// nil when the file is missing.
    static func url(for wallpaper: Wallpaper) -> URL? {
        guard wallpaper.isImported else {
            return Bundle.main.url(forResource: wallpaper.id, withExtension: "jpg")
        }
        guard let url = importURL(wallpaper.id), FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    /// Stores any image format iOS can read as an upright JPEG, at most 3000 px on its long side.
    static func save(_ data: Data, id: String) async throws {
        try await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
                  let image = downsampled(source, maxPixel: importMaxPixel)
            else { throw WallpaperFileError.unreadable }

            let jpeg = NSMutableData()
            guard let url = importURL(id),
                  let destination = CGImageDestinationCreateWithData(jpeg as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
            else { throw WallpaperFileError.writeFailed }
            let options: [CFString: Any] = [
                kCGImageDestinationLossyCompressionQuality: 0.95,
                // Transparent areas become black, not ImageIO's default white.
                kCGImageDestinationBackgroundColor: CGColor(gray: 0, alpha: 1)
            ]
            CGImageDestinationAddImage(destination, image, options as CFDictionary)
            guard CGImageDestinationFinalize(destination) else { throw WallpaperFileError.writeFailed }

            do {
                try FileManager.default.createDirectory(at: importFolder, withIntermediateDirectories: true)
                try (jpeg as Data).write(to: url, options: .atomic)
            } catch {
                throw WallpaperFileError.writeFailed
            }
        }.value
    }

    static func delete(id: String) {
        guard let url = importURL(id) else { return }
        try? FileManager.default.removeItem(at: url)
        // NSCache can't list its keys, so one id's sizes can't be evicted alone. Thumbnails rebuild on demand.
        cache.removeAllObjects()
    }

    static func data(for wallpaper: Wallpaper) -> Data? {
        url(for: wallpaper).flatMap { try? Data(contentsOf: $0) }
    }

    /// `maxPixel` is the long side in pixels, not points.
    static func thumbnail(for wallpaper: Wallpaper, maxPixel: CGFloat) async -> UIImage? {
        let size = Int(min(max(maxPixel, 1), 4096))
        let key = "\(wallpaper.id)@\(size)" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let url = Self.url(for: wallpaper),
                  let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions),
                  let image = downsampled(source, maxPixel: size)
            else { return nil }
            let thumbnail = UIImage(cgImage: image)
            cache.setObject(thumbnail, forKey: "\(wallpaper.id)@\(size)" as NSString, cost: image.bytesPerRow * image.height)
            return thumbnail
        }.value
    }

    // MARK: Helpers

    private static var sourceOptions: CFDictionary { [kCGImageSourceShouldCache: false] as CFDictionary }

    /// Only the UUIDs we generate are valid file names, so an id can never point outside the folder.
    private static func importURL(_ id: String) -> URL? {
        guard UUID(uuidString: id) != nil else { return nil }
        return importFolder.appending(path: id + ".jpg", directoryHint: .notDirectory)
    }

    /// Decodes at the target size with orientation applied. Never enlarges.
    private static func downsampled(_ source: CGImageSource, maxPixel: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, CGImageSourceGetPrimaryImageIndex(source), options as CFDictionary)
    }
}
