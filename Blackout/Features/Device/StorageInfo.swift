import Foundation

struct StorageInfo: Equatable, Sendable {
    let total: Int64
    let available: Int64

    var used: Int64 { min(max(total - available, 0), total) }
    var usedFraction: Double { total > 0 ? Double(used) / Double(total) : 0 }

    static func current() -> StorageInfo? {
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]
        guard let values = try? URL.homeDirectory.resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity, total > 0 else { return nil }

        // Simulators report 0 or nil for "important usage".
        if let important = values.volumeAvailableCapacityForImportantUsage, important > 0 {
            return StorageInfo(total: Int64(total), available: important)
        }
        guard let available = values.volumeAvailableCapacity else { return nil }
        return StorageInfo(total: Int64(total), available: Int64(available))
    }

    /// Decimal units, as in Apple Settings.
    static func format(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file, spellsOutZero: false))
    }
}
