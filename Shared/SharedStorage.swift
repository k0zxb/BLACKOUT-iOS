import Foundation

/// Storage visible to both the app and the widget extension.
/// The group identifier is injected into each target's Info.plist as `BlackoutAppGroup`.
enum SharedStorage {
    static let defaults: UserDefaults = {
        let info = Bundle.main.infoDictionary ?? [:]
        // AltStore and SideStore rename the group when they re-sign, and list the new name here.
        let resigned = info["ALTAppGroups"] as? [String] ?? []
        let groups = resigned + [info["BlackoutAppGroup"] as? String].compactMap { $0 }
        // Only a group this build is signed for has a container.
        guard let group = groups.first(where: {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        }), let shared = UserDefaults(suiteName: group) else { return .standard }
        return shared
    }()
}
