import SwiftUI
import UIKit

struct DeviceView: View {
    @Environment(DeviceMonitor.self) private var device

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BK.gap) {
                BatteryCard()
                StorageCard()
                DeviceSpecCard()
                Text("iOS doesn't let apps read battery health or cycle count.")
                    .font(.footnote).foregroundStyle(BK.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, BK.gap)
            .padding(.bottom, BK.section)
        }
        .refreshable { await device.refresh() }
        .screenBackground()
        .navigationTitle("Device")
    }
}

private struct DeviceSpecCard: View {
    @Environment(DeviceMonitor.self) private var device

    var body: some View {
        VStack(spacing: 0) {
            SpecRow(label: "Model", value: device.modelName)
            line
            SpecRow(label: "Identifier", value: DeviceModel.identifier)
            line
            SpecRow(label: "iOS version", value: device.systemVersion)
            line
            SpecRow(label: "Low Power Mode", value: device.isLowPower ? "On" : "Off")
            if let screen {
                line
                SpecRow(label: "Screen", value: Self.pixels(screen))
                line
                SpecRow(label: "Scale", value: "\(Int(screen.scale))x")
            }
        }
        .card()
    }

    private var line: some View {
        Rectangle().fill(BK.line).frame(height: 1)
    }

    private var screen: UIScreen? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
    }

    private static func pixels(_ screen: UIScreen) -> String {
        let size = screen.nativeBounds.size
        return "\(Int(size.width)) × \(Int(size.height)) px"
    }
}
