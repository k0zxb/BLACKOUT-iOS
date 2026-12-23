import SwiftUI

/// Battery and free storage between two hairlines. Opens the full device screen.
struct HomeDeviceStrip: View {
    @Environment(Store.self) private var store
    @Environment(DeviceMonitor.self) private var device
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 24))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 24))

        NavigationLink { DeviceView() } label: {
            layout {
                battery
                storage
            }
            .padding(.vertical, 18)
            .overlay(alignment: .top) { Rectangle().fill(BK.line).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(BK.line).frame(height: 1) }
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityHint("Opens device details")
        .accessibilityIdentifier("home.device")
        .padding(.horizontal, BK.margin)
    }

    @ViewBuilder
    private var battery: some View {
        if let level = device.batteryLevel {
            HomeReadout(label: "Battery", value: level.formatted(.percent.precision(.fractionLength(0))),
                        detail: device.batteryStatus, fraction: level, tint: store.accent)
        } else {
            HomeReadout(label: "Battery", value: "Unavailable")
        }
    }

    @ViewBuilder
    private var storage: some View {
        if let storage = device.storage {
            HomeReadout(label: "Storage", value: StorageInfo.format(storage.available),
                        detail: "free of \(StorageInfo.format(storage.total))",
                        fraction: storage.usedFraction)
        } else {
            HomeReadout(label: "Storage", value: "Unavailable")
        }
    }
}

private struct HomeReadout: View {
    let label: String
    let value: String
    var detail: String?
    var fraction: Double?
    var tint: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundStyle(BK.secondary)
            Text(value)
                .font(.system(.title2, design: .monospaced, weight: .light))
                .foregroundStyle(BK.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let fraction {
                SegmentMeter(fraction: fraction, tint: tint, segments: 16)
            }
            if let detail {
                Text(detail).font(.caption).foregroundStyle(BK.secondary)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
