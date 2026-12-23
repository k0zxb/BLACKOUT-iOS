import SwiftUI

struct StorageCard: View {
    @Environment(DeviceMonitor.self) private var device
    @Environment(Store.self) private var store

    private let note = "Available includes space iOS can free up when needed."

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Storage").font(.bkHeadline).foregroundStyle(BK.primary)
            if let storage = device.storage {
                details(storage)
            } else {
                Text("Unavailable").font(.bkReadout).foregroundStyle(BK.secondary)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text("iOS didn't report storage.").font(.bkBody).foregroundStyle(BK.secondary)
            }
        }
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Storage")
        .accessibilityValue(spokenValue)
    }

    @ViewBuilder
    private func details(_ storage: StorageInfo) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(StorageInfo.format(storage.available)).font(.bkReadout).foregroundStyle(BK.primary)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text("Available").font(.bkBody).foregroundStyle(BK.secondary)
        }
        SegmentMeter(fraction: storage.usedFraction, tint: store.accent)
        VStack(spacing: 0) {
            SpecRow(label: "Used", value: StorageInfo.format(storage.used))
            SpecRow(label: "Total", value: StorageInfo.format(storage.total))
        }
        Text(note).font(.footnote).foregroundStyle(BK.secondary)
    }

    private var spokenValue: String {
        guard let storage = device.storage else { return "Unavailable" }
        return "\(StorageInfo.format(storage.available)) available, \(StorageInfo.format(storage.used)) used of \(StorageInfo.format(storage.total)). \(note)"
    }
}
