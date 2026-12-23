import Foundation

/// Storage visible to both the app and the widget extension.
/// The group identifier is injected into each target's Info.plist as `BlackoutAppGroup`.
enum SharedStorage {
    static let defaults: UserDefaults = {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "BlackoutAppGroup") as? String,
              let shared = UserDefaults(suiteName: group) else { return .standard }
        return shared
    }()
}
