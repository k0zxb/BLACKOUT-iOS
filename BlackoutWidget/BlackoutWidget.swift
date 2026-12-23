import SwiftUI
import UIKit
import WidgetKit

@main
struct BlackoutWidgetBundle: WidgetBundle {
    var body: some Widget {
        ClockWidget()
        DateWidget()
        BatteryWidget()
        TextWidget()
    }
}

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        configuration(.clock, description: "The time, to the minute.")
    }
}

struct DateWidget: Widget {
    var body: some WidgetConfiguration {
        configuration(.date, description: "The day, and how far the month has come.", onLockScreen: true)
    }
}

struct BatteryWidget: Widget {
    var body: some WidgetConfiguration {
        configuration(.battery, description: "Battery level. iOS decides how often it updates.", onLockScreen: true)
    }
}

struct TextWidget: Widget {
    var body: some WidgetConfiguration {
        configuration(.text, description: "A few words of your own.")
    }
}

private extension Widget {
    func configuration(_ kind: WidgetKind, description: String, onLockScreen: Bool = false) -> some WidgetConfiguration {
        let home: [WidgetFamily] = [.systemSmall, .systemMedium]
        let lock: [WidgetFamily] = [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        return StaticConfiguration(kind: kind.widgetKind, provider: BlackoutProvider(kind: kind)) { entry in
            BlackoutWidgetView(entry: entry)
        }
        .configurationDisplayName(kind.title)
        .description(description)
        .supportedFamilies(onLockScreen ? home + lock : home)
        .contentMarginsDisabled() // WidgetFace brings its own, so the in-app preview matches.
    }
}

// MARK: Timeline

struct BlackoutEntry: TimelineEntry {
    let date: Date
    let design: WidgetDesign
    var batteryLevel: Double?
    var isCharging = false
}

struct BlackoutProvider: TimelineProvider {
    let kind: WidgetKind

    func placeholder(in context: Context) -> BlackoutEntry {
        BlackoutEntry(date: .now, design: .load(kind))
    }

    func getSnapshot(in context: Context, completion: @escaping (BlackoutEntry) -> Void) {
        let kind = self.kind
        Task { @MainActor in completion(Self.currentEntry(kind)) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BlackoutEntry>) -> Void) {
        let kind = self.kind
        Task { @MainActor in completion(Self.timeline(kind)) }
    }

    @MainActor
    private static func currentEntry(_ kind: WidgetKind) -> BlackoutEntry {
        var entry = BlackoutEntry(date: .now, design: .load(kind))
        guard kind == .battery else { return entry }
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        // iOS reports -1 when the level is unknown.
        entry.batteryLevel = device.batteryLevel < 0 ? nil : Double(device.batteryLevel)
        entry.isCharging = device.batteryState == .charging
        return entry
    }

    @MainActor
    private static func timeline(_ kind: WidgetKind) -> Timeline<BlackoutEntry> {
        let entry = currentEntry(kind)
        let calendar = Calendar.current
        switch kind {
        case .clock:
            let minute = calendar.dateInterval(of: .minute, for: entry.date)?.start ?? entry.date
            let entries = (0..<60).map {
                BlackoutEntry(date: minute.addingTimeInterval(Double($0) * 60), design: entry.design)
            }
            return Timeline(entries: entries, policy: .atEnd)
        case .date:
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: entry.date) ?? entry.date.addingTimeInterval(86_400)
            let midnight = calendar.startOfDay(for: tomorrow)
            // The second entry turns the page on time even if iOS delays the reload.
            return Timeline(entries: [entry, BlackoutEntry(date: midnight, design: entry.design)], policy: .after(midnight))
        case .battery:
            return Timeline(entries: [entry], policy: .after(entry.date.addingTimeInterval(15 * 60)))
        case .text:
            return Timeline(entries: [entry], policy: .never)
        }
    }
}

// MARK: Views

struct BlackoutWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let entry: BlackoutEntry

    var body: some View {
        content.containerBackground(Color(hex: entry.design.backgroundHex), for: .widget)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline:
            if entry.design.kind == .battery {
                BatteryAccessory(level: entry.batteryLevel, isCharging: entry.isCharging)
            } else {
                DateAccessory(date: entry.date)
            }
        default:
            WidgetFace(design: visibleDesign, date: entry.date, batteryLevel: entry.batteryLevel, isCharging: entry.isCharging)
        }
    }

    /// StandBy drops the background and shows black, so the ink has to suit black.
    private var visibleDesign: WidgetDesign {
        var design = entry.design
        if !showsBackground { design.backgroundHex = "#000000" }
        return design
    }
}

private struct BatteryAccessory: View {
    @Environment(\.widgetFamily) private var family
    let level: Double?
    let isCharging: Bool

    private var percent: String { level?.formatted(.percent.precision(.fractionLength(0))) ?? "Unavailable" }
    private var symbol: String { isCharging ? "bolt.fill" : "battery.100" }

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("Battery \(percent)", systemImage: symbol)
        case .accessoryCircular:
            Gauge(value: level ?? 0) {
                Image(systemName: symbol)
            } currentValueLabel: {
                if let level {
                    Text(Int((level * 100).rounded()), format: .number)
                } else {
                    Image(systemName: "questionmark")
                }
            }
            .gaugeStyle(.accessoryCircular)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Battery \(percent)")
        default:
            VStack(alignment: .leading, spacing: 2) {
                Text(isCharging ? "Charging" : "Battery").font(.headline).widgetAccentable()
                Text(percent)
                Gauge(value: level ?? 0) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct DateAccessory: View {
    @Environment(\.widgetFamily) private var family
    let date: Date

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: -2) {
                    Text(date, format: .dateTime.weekday(.abbreviated)).font(.caption2.weight(.medium)).widgetAccentable()
                    Text(Calendar.current.component(.day, from: date), format: .number).font(.title2.weight(.medium))
                }
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(6)
            }
            .accessibilityElement(children: .combine)
        default:
            VStack(alignment: .leading, spacing: 2) {
                Text(date, format: .dateTime.weekday(.wide)).font(.headline).widgetAccentable()
                Text(date, format: .dateTime.day().month(.wide))
                Gauge(value: monthProgress) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var monthProgress: Double {
        let calendar = Calendar.current
        let days = calendar.range(of: .day, in: .month, for: date)?.count ?? 31
        return Double(calendar.component(.day, from: date)) / Double(days)
    }
}
