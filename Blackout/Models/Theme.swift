import Foundation

/// A saved configuration: accent, wallpaper, icon set and widget typeface.
struct Theme: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var detail: String
    var accentHex: String
    var wallpaperID: String
    /// An `IconPack.id` or an `IconCollection.id`.
    var iconPackID: String
    var typeface: Typeface
    var isCustom = false
}

extension Theme {
    static let builtIn: [Theme] = [
        .init(id: "absolute", name: "Absolute", detail: "Nothing extra", accentHex: "#FFFFFF",
              wallpaperID: "wp_eclipse", iconPackID: "ink", typeface: .mono),
        .init(id: "signal", name: "Signal", detail: "One red note", accentHex: "#FF3B30",
              wallpaperID: "wp_signal", iconPackID: "signal", typeface: .mono),
        .init(id: "graphite", name: "Graphite", detail: "Quiet metal", accentHex: "#B8B8B8",
              wallpaperID: "wp_graphite", iconPackID: "graphite", typeface: .sans),
        .init(id: "editorial", name: "Editorial", detail: "Paper and ink", accentHex: "#EDE8DF",
              wallpaperID: "wp_silk", iconPackID: "paper", typeface: .serif),
        .init(id: "survey", name: "Survey", detail: "Field instrument", accentHex: "#FF9F0A",
              wallpaperID: "wp_topography", iconPackID: "outline", typeface: .mono),
        .init(id: "night", name: "Night Shift", detail: "Low light", accentHex: "#7A7A7A",
              wallpaperID: "wp_void", iconPackID: "stealth", typeface: .rounded)
    ]
}
