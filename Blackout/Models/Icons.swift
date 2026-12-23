import SwiftUI

enum IconWeight: String, Codable, CaseIterable, Identifiable {
    case light, regular, semibold, heavy

    var id: String { rawValue }
    var fontWeight: Font.Weight {
        switch self {
        case .light: .light
        case .regular: .regular
        case .semibold: .semibold
        case .heavy: .heavy
        }
    }
}

struct IconStyle: Codable, Hashable {
    var foregroundHex = "#FFFFFF"
    var backgroundHex = "#000000"
    /// nil exports without a border; on-screen tiles still get a faint hairline so black shows on black.
    var borderHex: String?
    var weight = IconWeight.regular
    /// Glyph size as a fraction of the tile, 0.3...0.6.
    var scale = 0.42
}

/// An app a user can make a Home Screen icon for. `symbols[0]` is the default glyph.
struct IconApp: Identifiable, Hashable {
    let id: String
    let name: String
    let symbols: [String]
}

struct IconPack: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let style: IconStyle
}

struct IconOverride: Codable, Hashable {
    var symbol: String
    var style: IconStyle
}

/// A user-made icon set: one base style plus per-app overrides keyed by `IconApp.id`.
struct IconCollection: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var style: IconStyle
    var overrides: [String: IconOverride] = [:]

    func resolved(_ app: IconApp) -> IconOverride {
        overrides[app.id] ?? IconOverride(symbol: app.symbols[0], style: style)
    }
}

extension IconApp {
    static let all: [IconApp] = [
        .init(id: "phone", name: "Phone", symbols: ["phone.fill", "phone", "phone.circle"]),
        .init(id: "messages", name: "Messages", symbols: ["message.fill", "message", "bubble.left.and.bubble.right"]),
        .init(id: "mail", name: "Mail", symbols: ["envelope.fill", "envelope", "paperplane"]),
        .init(id: "safari", name: "Safari", symbols: ["safari", "safari.fill", "globe"]),
        .init(id: "camera", name: "Camera", symbols: ["camera.fill", "camera", "camera.aperture"]),
        .init(id: "photos", name: "Photos", symbols: ["photo.fill", "photo", "photo.on.rectangle"]),
        .init(id: "music", name: "Music", symbols: ["music.note", "music.note.list", "headphones"]),
        .init(id: "maps", name: "Maps", symbols: ["map.fill", "map", "location.fill"]),
        .init(id: "calendar", name: "Calendar", symbols: ["calendar", "calendar.circle", "calendar.badge.clock"]),
        .init(id: "clock", name: "Clock", symbols: ["clock.fill", "clock", "timer"]),
        .init(id: "weather", name: "Weather", symbols: ["cloud.sun.fill", "cloud", "sun.max"]),
        .init(id: "notes", name: "Notes", symbols: ["note.text", "square.and.pencil", "pencil.line"]),
        .init(id: "reminders", name: "Reminders", symbols: ["checklist", "checkmark.circle", "list.bullet"]),
        .init(id: "settings", name: "Settings", symbols: ["gearshape.fill", "gearshape", "slider.horizontal.3"]),
        .init(id: "wallet", name: "Wallet", symbols: ["creditcard.fill", "creditcard", "wallet.pass"]),
        .init(id: "health", name: "Health", symbols: ["heart.fill", "heart", "waveform.path.ecg"]),
        .init(id: "files", name: "Files", symbols: ["folder.fill", "folder", "doc"]),
        .init(id: "appstore", name: "App Store", symbols: ["bag.fill", "bag", "square.grid.2x2"]),
        .init(id: "podcasts", name: "Podcasts", symbols: ["mic.fill", "mic", "dot.radiowaves.left.and.right"]),
        .init(id: "video", name: "Video", symbols: ["play.rectangle.fill", "play.fill", "tv"]),
        .init(id: "books", name: "Books", symbols: ["book.fill", "book", "books.vertical"]),
        .init(id: "calculator", name: "Calculator", symbols: ["plus.forwardslash.minus", "function", "number"]),
        .init(id: "contacts", name: "Contacts", symbols: ["person.fill", "person", "person.2"]),
        .init(id: "home", name: "Home", symbols: ["house.fill", "house", "lightbulb"])
    ]
}

extension IconPack {
    static let all: [IconPack] = [
        .init(id: "ink", name: "Ink", detail: "White on pure black",
              style: IconStyle()),
        .init(id: "outline", name: "Outline", detail: "Hairline border, light glyphs",
              style: IconStyle(borderHex: "#4A4A4A", weight: .light)),
        .init(id: "paper", name: "Paper", detail: "Black on white",
              style: IconStyle(foregroundHex: "#000000", backgroundHex: "#F2F2F2", weight: .semibold)),
        .init(id: "graphite", name: "Graphite", detail: "Silver on charcoal",
              style: IconStyle(foregroundHex: "#C8C8C8", backgroundHex: "#1C1C1C")),
        .init(id: "stealth", name: "Stealth", detail: "Barely there",
              style: IconStyle(foregroundHex: "#5A5A5A", backgroundHex: "#000000", weight: .semibold)),
        .init(id: "signal", name: "Signal", detail: "Red on black",
              style: IconStyle(foregroundHex: "#FF3B30", backgroundHex: "#000000", weight: .semibold))
    ]
}
