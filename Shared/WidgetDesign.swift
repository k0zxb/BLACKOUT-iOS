import SwiftUI

enum WidgetKind: String, Codable, CaseIterable, Identifiable {
    case clock, date, battery, text

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// WidgetKit `kind` string.
    var widgetKind: String { "app.blackout.widget.\(rawValue)" }
}

enum Typeface: String, Codable, CaseIterable, Identifiable {
    case mono, sans, rounded, serif

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var design: Font.Design {
        switch self {
        case .mono: .monospaced
        case .sans: .default
        case .rounded: .rounded
        case .serif: .serif
        }
    }
}

/// The user's saved look for one kind of widget.
struct WidgetDesign: Codable, Equatable {
    static let maxTextLength = 60

    var kind: WidgetKind
    var accentHex = "#FFFFFF"
    var backgroundHex = "#000000"
    var typeface = Typeface.mono
    /// Used by the `.text` widget only.
    var text = "Less, but better."

    private static func key(_ kind: WidgetKind) -> String { "widget.\(kind.rawValue)" }

    static func load(_ kind: WidgetKind) -> WidgetDesign {
        guard let data = SharedStorage.defaults.data(forKey: key(kind)),
              let design = try? JSONDecoder().decode(WidgetDesign.self, from: data)
        else { return WidgetDesign(kind: kind) }
        return design
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        SharedStorage.defaults.set(data, forKey: Self.key(kind))
    }

    static func removeAll() {
        WidgetKind.allCases.forEach { SharedStorage.defaults.removeObject(forKey: key($0)) }
    }
}
