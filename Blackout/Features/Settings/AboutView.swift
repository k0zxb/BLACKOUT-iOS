import SwiftUI

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BK.section) {
                VStack(alignment: .leading, spacing: 20) {
                    BlackoutMark(size: 56).accessibilityHidden(true)
                    Wordmark(height: 20)
                    Text("Dark wallpapers, icon sets, widgets and themes that belong together, with a clear view of your battery and storage.")
                        .font(.bkBody).foregroundStyle(BK.secondary)
                }
                VStack(spacing: 0) {
                    SpecRow(label: "Version", value: info("CFBundleShortVersionString"))
                    SpecRow(label: "Build", value: info("CFBundleVersion"))
                }
                .card()
                SettingsFacts(title: "What iOS allows", facts: [
                    .init(title: "Wallpaper", detail: "Apps can't set your wallpaper. BLACKOUT saves the image to Photos, and you set it from there."),
                    .init(title: "Icons", detail: "Apps can't replace system icons or the icons of other apps. You add custom icons to the Home Screen yourself."),
                    .init(title: "Widgets", detail: "Apps can't place widgets for you. Design one here, then add it by touching and holding the Home Screen."),
                    .init(title: "Themes", detail: "Applying a theme changes BLACKOUT and the look of its widgets. The rest of your iPhone stays as it is.")
                ])
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .screenBackground()
        .navigationTitle("About BLACKOUT")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func info(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "Unknown"
    }
}

/// A card of short titled statements.
struct SettingsFacts: View {
    struct Fact: Identifiable {
        let title: String
        let detail: String
        var id: String { title }
    }

    let title: String
    let facts: [Fact]

    var body: some View {
        SettingsSection(title: title) {
            ForEach(facts) { fact in
                if fact.id != facts.first?.id { SettingsHairline() }
                VStack(alignment: .leading, spacing: 4) {
                    Text(fact.title).font(.bkHeadline).foregroundStyle(BK.primary)
                    Text(fact.detail).font(.bkBody).foregroundStyle(BK.secondary)
                }
                .padding(.vertical, 14)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
