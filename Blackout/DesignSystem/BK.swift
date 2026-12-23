import SwiftUI

/// Design tokens. Black, charcoal, hairlines and white type; colour comes only from the user's accent.
enum BK {
    static let background = Color.black
    static let surface = Color(hex: "#101010")
    static let raised = Color(hex: "#1A1A1A")
    static let line = Color(hex: "#262626")
    static let primary = Color.white
    static let secondary = Color(hex: "#8E8E8E")

    /// Screen side margin.
    static let margin: CGFloat = 20
    /// Gap between cards.
    static let gap: CGFloat = 12
    /// Gap between sections.
    static let section: CGFloat = 36
    static let radius: CGFloat = 20
    static let smallRadius: CGFloat = 12

    static let spring = Animation.spring(response: 0.38, dampingFraction: 0.86)
}

extension Font {
    /// Screen titles.
    static let bkTitle = Font.system(.largeTitle, weight: .semibold)
    /// Card titles.
    static let bkHeadline = Font.system(.headline, weight: .semibold)
    static let bkBody = Font.system(.subheadline)
    /// Small technical labels and values. Never use for sentences.
    static let bkLabel = Font.system(.caption, design: .monospaced, weight: .medium)
    /// Large numeric readouts.
    static let bkReadout = Font.system(.largeTitle, design: .monospaced, weight: .light)
}
