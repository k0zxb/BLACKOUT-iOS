import SwiftUI

@main
struct BlackoutApp: App {
    @State private var store: Store
    @State private var device = DeviceMonitor()

    init() {
        #if DEBUG
        // UI tests start from a clean slate.
        if ProcessInfo.processInfo.arguments.contains("-resetState") {
            if let bundleID = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: bundleID) }
            WidgetDesign.removeAll()
        }
        #endif
        _store = State(initialValue: Store())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(device)
                .tint(store.accent)
                .preferredColorScheme(.dark)
        }
    }
}
