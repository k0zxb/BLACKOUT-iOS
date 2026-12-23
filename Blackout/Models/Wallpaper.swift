import Foundation

enum WallpaperCategory: String, Codable, CaseIterable, Identifiable {
    case oled, minimal, geometric, texture, space, imported

    var id: String { rawValue }
    var title: String {
        switch self {
        case .oled: "OLED Black"
        case .imported: "Imported"
        default: rawValue.capitalized
        }
    }
}

struct Wallpaper: Codable, Identifiable, Hashable {
    /// Bundled: file name in Resources/Wallpapers without ".jpg". Imported: a UUID string.
    let id: String
    var name: String
    let category: WallpaperCategory

    var isImported: Bool { category == .imported }
}

/// A user-made group of wallpapers.
struct WallpaperCollection: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var wallpaperIDs: [String] = []
}

extension Wallpaper {
    static let bundled: [Wallpaper] = [
        .init(id: "wp_void", name: "Void", category: .oled),
        .init(id: "wp_horizon", name: "Horizon", category: .oled),
        .init(id: "wp_filament", name: "Filament", category: .oled),
        .init(id: "wp_signal", name: "Signal", category: .oled),
        .init(id: "wp_edge", name: "Edge", category: .oled),
        .init(id: "wp_monolith", name: "Monolith", category: .minimal),
        .init(id: "wp_aperture", name: "Aperture", category: .minimal),
        .init(id: "wp_halfmoon", name: "Half Moon", category: .minimal),
        .init(id: "wp_threshold", name: "Threshold", category: .minimal),
        .init(id: "wp_matrix", name: "Dot Matrix", category: .geometric),
        .init(id: "wp_concentric", name: "Concentric", category: .geometric),
        .init(id: "wp_lattice", name: "Lattice", category: .geometric),
        .init(id: "wp_halftone", name: "Halftone", category: .geometric),
        .init(id: "wp_graphite", name: "Graphite", category: .texture),
        .init(id: "wp_silk", name: "Silk", category: .texture),
        .init(id: "wp_strata", name: "Strata", category: .texture),
        .init(id: "wp_topography", name: "Topography", category: .texture),
        .init(id: "wp_eclipse", name: "Eclipse", category: .space),
        .init(id: "wp_orbit", name: "Orbit", category: .space),
        .init(id: "wp_starfield", name: "Starfield", category: .space)
    ]
    static let featuredIDs = ["wp_eclipse", "wp_silk", "wp_horizon", "wp_topography", "wp_matrix"]
}
