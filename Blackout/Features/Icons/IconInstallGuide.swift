import SwiftUI

/// Opens the install guide.
struct IconGuideButton: View {
    @State private var isPresented = false

    var body: some View {
        Button("How to install icons") { isPresented = true }
            .buttonStyle(SecondaryButtonStyle())
            .accessibilityIdentifier("icons.install")
            .sheet(isPresented: $isPresented) { IconInstallGuide() }
    }
}

private struct IconInstallGuide: View {
    private static let steps = [
        "Save the icons you want to Photos.",
        "Open the Shortcuts app and tap + to make a new shortcut.",
        "Search for the action Open App and add it.",
        "Tap App in the action, then choose the app this icon should open.",
        "Tap Share, then Add to Home Screen. On some iOS versions it's under Details, or in the menu on the shortcut's name.",
        "Tap the icon image, tap Choose Photo, then pick the icon you saved.",
        "Type the app's name, then tap Add.",
        "Repeat for each app."
    ]
    private static let notes = [
        "An app can't replace system icons. These are shortcuts that open the app for you.",
        "Notification badges don't show on shortcuts.",
        "Keep the original apps. To hide one, touch and hold it, tap Remove App, then Remove from Home Screen. It stays in the App Library."
    ]

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var couldNotOpen = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: BK.section) {
                    stepList
                    Button("Open Shortcuts", action: openShortcuts)
                        .buttonStyle(PrimaryButtonStyle())
                    noteList
                }
                .padding(.horizontal, BK.margin)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .screenBackground()
            .navigationTitle("Install icons")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .alert("Shortcuts didn't open", isPresented: $couldNotOpen) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Open it from your Home Screen. If you removed it, you can get it again from the App Store.")
            }
        }
    }

    private var stepList: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(index + 1)").font(.bkLabel).foregroundStyle(BK.secondary)
                    Text(step).font(.bkBody).foregroundStyle(BK.primary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .card()
    }

    private var noteList: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Good to know")
            ForEach(Self.notes, id: \.self) { note in
                Text(note).font(.bkBody).foregroundStyle(BK.secondary)
            }
        }
    }

    private func openShortcuts() {
        guard let url = URL(string: "shortcuts://") else { return }
        store.haptic()
        openURL(url) { accepted in couldNotOpen = !accepted }
    }
}
