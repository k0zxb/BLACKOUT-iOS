import SwiftUI

struct BatteryCard: View {
    @Environment(Store.self) private var store
    @Environment(DeviceMonitor.self) private var device

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Battery").font(.bkHeadline).foregroundStyle(BK.primary)
                Spacer(minLength: 16)
                Text(device.batteryStatus).font(.bkLabel).foregroundStyle(BK.secondary)
            }
            if let level = device.batteryLevel {
                Text("\(Int((level * 100).rounded()))%").font(.bkReadout).foregroundStyle(BK.primary)
                SegmentMeter(fraction: level, tint: store.accent)
            } else {
                Text(Self.unavailableMessage).font(.bkBody).foregroundStyle(BK.secondary)
            }
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private static var unavailableMessage: String {
        #if targetEnvironment(simulator)
        return "The simulator has no battery to read."
        #else
        return "iOS isn't reporting a battery level right now."
        #endif
    }
}
