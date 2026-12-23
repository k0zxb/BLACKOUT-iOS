import Combine
import Observation
import UIKit

/// Live battery, power and storage readings. Created once at the app root.
@MainActor @Observable
final class DeviceMonitor {
    /// 0...1, nil when iOS reports unknown.
    var batteryLevel: Double?
    var batteryState: UIDevice.BatteryState = .unknown
    var isLowPower = false
    var storage: StorageInfo?
    let modelName = DeviceModel.name
    let systemVersion = UIDevice.current.systemVersion

    @ObservationIgnored private var changes: AnyCancellable?

    var isCharging: Bool { batteryState == .charging }

    var batteryStatus: String {
        switch batteryState {
        case .charging: "Charging"
        case .full: "Full"
        case .unplugged: "On battery"
        case .unknown: "Unavailable"
        @unknown default: "Unavailable"
        }
    }

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let names: [Notification.Name] = [
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification,
            .NSProcessInfoPowerStateDidChange,
            UIApplication.didBecomeActiveNotification
        ]
        // The power state notification arrives on a background queue, so hop to main first.
        changes = Publishers.MergeMany(names.map { NotificationCenter.default.publisher(for: $0) })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        refresh()
    }

    func refresh() {
        let level = UIDevice.current.batteryLevel
        batteryLevel = level < 0 ? nil : Double(level)
        batteryState = UIDevice.current.batteryState
        isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        // The capacity query can block while iOS works out purgeable space.
        Task { [weak self] in
            let latest = await Task.detached(priority: .utility) { StorageInfo.current() }.value
            self?.storage = latest
        }
    }
}
