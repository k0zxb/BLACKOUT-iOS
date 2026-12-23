import SwiftUI
import WidgetKit

extension WidgetDesign {
    /// False when the accent would vanish into the background, e.g. a white theme accent on a white widget.
    var isAccentVisible: Bool {
        func luminance(_ hex: String) -> Float {
            let color = Color(hex: hex).resolve(in: EnvironmentValues())
            return 0.2126 * color.linearRed + 0.7152 * color.linearGreen + 0.0722 * color.linearBlue
        }
        let accent = luminance(accentHex), background = luminance(backgroundHex)
        return (max(accent, background) + 0.05) / (min(accent, background) + 0.05) >= 1.5
    }
}

/// The one rendering of a widget, used by the extension and the in-app previews.
/// Fills its container and brings its own margins; the caller paints the background.
struct WidgetFace: View {
    let design: WidgetDesign
    let date: Date
    let batteryLevel: Double?
    let isCharging: Bool

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height * 1.4
            // Everything scales from a 158 pt tall widget, so any preview size looks the same as the real one.
            let unit = max(min(proxy.size.height / 158, proxy.size.width / (isWide ? 338 : 158)), 0.1)
            WidgetFaceContent(design: design, date: date, batteryLevel: batteryLevel, isCharging: isCharging,
                              isWide: isWide, unit: unit)
                .padding(16 * unit)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
    }

    private var summary: String {
        switch design.kind {
        case .clock:
            return date.formatted(date: .omitted, time: .shortened)
        case .date:
            return date.formatted(date: .complete, time: .omitted)
        case .battery:
            guard let batteryLevel else { return "Battery level unavailable" }
            let percent = batteryLevel.formatted(.percent.precision(.fractionLength(0)))
            return isCharging ? "Battery \(percent), charging" : "Battery \(percent)"
        case .text:
            return design.text.isEmpty ? "Add text in BLACKOUT" : design.text
        }
    }
}

private struct WidgetFaceContent: View {
    let design: WidgetDesign
    let date: Date
    let batteryLevel: Double?
    let isCharging: Bool
    let isWide: Bool
    let unit: CGFloat

    private var calendar: Calendar { .current }
    private var ink: Color { Color(hex: design.backgroundHex).contrastingInk }
    private var emphasis: Color { design.isAccentVisible ? Color(hex: design.accentHex) : ink }

    var body: some View {
        Group {
            switch design.kind {
            case .clock: if isWide { wideClock } else { smallClock }
            case .date: if isWide { wideDate } else { smallDate }
            case .battery: if isWide { wideBattery } else { smallBattery }
            case .text: message
            }
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: Clock

    private var smallClock: some View {
        VStack(alignment: .leading, spacing: -12 * unit) {
            HStack(alignment: .firstTextBaseline, spacing: 6 * unit) {
                readout(Text(hour), size: 56)
                if let period { label(period) }
            }
            readout(Text(minute), size: 56).foregroundStyle(emphasis).widgetAccentable()
        }
    }

    private var wideClock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                label(date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                Spacer(minLength: 8 * unit)
                if let period { label(period) }
            }
            Spacer(minLength: 0)
            readout(Text(highlighting(minute, after: hour + ":")), size: 76)
            Spacer(minLength: 0)
            segments(60, lit: calendar.component(.minute, from: date) + 1, height: 10)
        }
    }

    // Formatting an hour on its own adds words in some languages ("09 Uhr"), so digits are built from components.
    private var usesTwelveHours: Bool {
        let pattern = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "HH"
        return !pattern.contains("H") && !pattern.contains("k")
    }

    private var hour: String {
        let hour = calendar.component(.hour, from: date)
        guard usesTwelveHours else { return hour.formatted(.number.precision(.integerLength(2))) }
        return (hour % 12 == 0 ? 12 : hour % 12).formatted()
    }

    private var minute: String {
        calendar.component(.minute, from: date).formatted(.number.precision(.integerLength(2)))
    }

    private var period: String? {
        guard usesTwelveHours else { return nil }
        return calendar.component(.hour, from: date) < 12 ? calendar.amSymbol : calendar.pmSymbol
    }

    // MARK: Date

    private var day: Int { calendar.component(.day, from: date) }
    private var daysInMonth: Int { calendar.range(of: .day, in: .month, for: date)?.count ?? 31 }
    private var weekdayName: String { date.formatted(.dateTime.weekday(.wide)) }
    private var monthName: String { date.formatted(.dateTime.month(.wide)) }

    private var smallDate: some View {
        VStack(alignment: .leading, spacing: 0) {
            label(weekdayName, color: emphasis)
            Spacer(minLength: 0)
            readout(Text(day.formatted()), size: 60)
            Spacer(minLength: 0)
            label(monthName).padding(.bottom, 6 * unit)
            segments(daysInMonth, lit: day, height: 8)
        }
    }

    private var wideDate: some View {
        HStack(spacing: 16 * unit) {
            VStack(alignment: .leading, spacing: 0) {
                label(weekdayName, color: emphasis)
                Spacer(minLength: 0)
                readout(Text(day.formatted()), size: 76)
                Spacer(minLength: 0)
                label(monthName)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            monthGrid
        }
    }

    /// One dot per day, laid out like a calendar page.
    private var monthGrid: some View {
        let firstDay = calendar.dateInterval(of: .month, for: date)?.start ?? date
        let blanks = (calendar.component(.weekday, from: firstDay) - calendar.firstWeekday + 7) % 7
        let rows = (blanks + daysInMonth + 6) / 7
        return VStack(spacing: 10 * unit) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 10 * unit) {
                    ForEach(0..<7, id: \.self) { column in
                        Circle()
                            .fill(dotColor(for: row * 7 + column - blanks + 1))
                            .frame(width: 12 * unit, height: 12 * unit)
                    }
                }
            }
        }
        .widgetAccentable()
    }

    private func dotColor(for number: Int) -> Color {
        if number < 1 || number > daysInMonth { return .clear }
        if number == day { return emphasis }
        return ink.opacity(number < day ? 0.45 : 0.18)
    }

    // MARK: Battery

    private var smallBattery: some View {
        VStack(alignment: .leading, spacing: 0) {
            batteryHeader
            Spacer(minLength: 0)
            batteryReadout(size: 48)
            Spacer(minLength: 0)
            batterySegments(10, height: 24)
        }
    }

    private var wideBattery: some View {
        HStack(spacing: 20 * unit) {
            VStack(alignment: .leading, spacing: 0) {
                batteryHeader
                Spacer(minLength: 0)
                batteryReadout(size: 60)
            }
            .frame(width: 146 * unit, alignment: .leading)
            batterySegments(20, height: nil)
        }
    }

    private var batteryHeader: some View {
        HStack(spacing: 4 * unit) {
            if isCharging && batteryLevel != nil {
                Image(systemName: "bolt.fill").font(.system(size: 11 * unit)).foregroundStyle(emphasis)
                label("Charging")
            } else {
                label("Battery")
            }
        }
    }

    @ViewBuilder
    private func batteryReadout(size: CGFloat) -> some View {
        if let batteryLevel {
            readout(Text(batteryLevel.formatted(.percent.precision(.fractionLength(0)))), size: size)
        } else {
            readout(Text("Unavailable"), size: 20)
        }
    }

    private func batterySegments(_ count: Int, height: CGFloat?) -> some View {
        let level = min(max(batteryLevel ?? 0, 0), 1)
        return segments(count, lit: Int((level * Double(count)).rounded(.up)), height: height)
    }

    // MARK: Text

    private var message: some View {
        let text = design.text.trimmingCharacters(in: .whitespacesAndNewlines)
        // The last word carries the accent.
        let split = text.lastIndex(of: " ").map { text.index(after: $0) } ?? text.startIndex
        return Group {
            if text.isEmpty {
                label("Add text in BLACKOUT")
            } else {
                Text(highlighting(String(text[split...]), after: String(text[..<split])))
                    .font(.system(size: messageSize(text) * unit, weight: .regular, design: design.typeface.design))
                    .minimumScaleFactor(0.5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    /// Largest size that fills the widget without splitting ordinary words; a character is about 0.62 em wide.
    private func messageSize(_ text: String) -> CGFloat {
        let width: CGFloat = isWide ? 306 : 126
        let longestWord = text.split(separator: " ").map(\.count).max() ?? 1
        let byArea = (width * 126 / CGFloat(text.count)).squareRoot() * 0.95
        let byWord = max(width / (0.62 * CGFloat(longestWord)), 14)
        return min(byArea, byWord, 44)
    }

    // MARK: Parts

    private func highlighting(_ tail: String, after head: String) -> AttributedString {
        var result = AttributedString(head)
        var end = AttributedString(tail)
        end.foregroundColor = emphasis
        result.append(end)
        return result
    }

    private func readout(_ text: Text, size: CGFloat) -> some View {
        text
            .font(.system(size: size * unit, weight: .light, design: design.typeface.design))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    private func label(_ text: String, color: Color? = nil) -> some View {
        Text(text)
            .font(.system(size: 13 * unit, weight: .medium, design: design.typeface.design))
            .foregroundStyle(color ?? ink.opacity(0.65))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func segments(_ count: Int, lit: Int, height: CGFloat?) -> some View {
        HStack(spacing: 2 * unit) {
            ForEach(0..<count, id: \.self) { index in
                RoundedRectangle(cornerRadius: unit).fill(index < lit ? emphasis : ink.opacity(0.18))
            }
        }
        .frame(height: height.map { $0 * unit })
        .widgetAccentable()
    }
}
