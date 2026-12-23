import SwiftUI

/// Pushed from Home, which owns the NavigationStack.
struct SettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BK.section) {
                SettingsAppearance()
                SettingsPreferences()
                SettingsSection(title: "Information") {
                    SettingsLink(title: "About BLACKOUT") { AboutView() }
                    SettingsHairline()
                    SettingsLink(title: "Privacy") { PrivacyView() }
                }
                SettingsReset()
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 12)
            .padding(.bottom, 48)
        }
        .screenBackground()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: Sections

private struct SettingsAppearance: View {
    @Environment(Store.self) private var store

    var body: some View {
        SettingsSection(
            title: "Appearance",
            footer: "The accent colors buttons and active states inside BLACKOUT. Applying a theme replaces it."
        ) {
            HexPicker(title: "Accent", hex: store.binding(\.accentHex))
                .padding(.vertical, 12)
            SettingsHairline()
            SettingsPicker(title: "Card surface", path: \.surface) {
                ForEach(SurfaceStyle.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            SettingsHairline()
            SettingsPicker(title: "Wallpaper columns", path: \.wallpaperColumns) {
                ForEach([2, 3], id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

private struct SettingsPreferences: View {
    @Environment(Store.self) private var store

    var body: some View {
        SettingsSection(title: "App preferences") {
            SettingsPicker(title: "Open on launch", path: \.launchTab) {
                ForEach(AppTab.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.menu)
            SettingsHairline()
            SettingsToggle(title: "Haptics", detail: "Light taps when you make a choice.", isOn: store.binding(\.hapticsEnabled))
                .accessibilityIdentifier("settings.haptics")
                .onChange(of: store.data.hapticsEnabled) { store.haptic() }
            SettingsHairline()
            SettingsToggle(
                title: "Animations",
                detail: "Reduce Motion in iOS Settings also turns these off.",
                isOn: store.binding(\.animationsEnabled)
            )
        }
    }
}

private struct SettingsReset: View {
    @Environment(Store.self) private var store
    @State private var confirmsReset = false
    @State private var confirmsErase = false

    var body: some View {
        SettingsSection(title: "Reset") {
            Button { confirmsReset = true } label: {
                Text("Reset preferences").foregroundStyle(BK.primary).settingsRow()
            }
            .buttonStyle(.plain)
            .confirmationDialog("Reset preferences?", isPresented: $confirmsReset, titleVisibility: .visible) {
                Button("Reset preferences", role: .destructive) {
                    store.resetPreferences()
                    store.haptic(.medium)
                    store.notify("Preferences reset")
                }
            } message: {
                Text("Card surface, wallpaper columns, launch tab, haptics and animations return to their defaults. Your accent, themes, wallpapers, icons, widget designs and favorites are kept.")
            }

            SettingsHairline()

            Button { confirmsErase = true } label: {
                Text("Erase everything").foregroundStyle(.red).settingsRow()
            }
            .buttonStyle(.plain)
            .confirmationDialog("Erase everything?", isPresented: $confirmsErase, titleVisibility: .visible) {
                Button("Erase everything", role: .destructive) {
                    store.eraseEverything()
                    store.haptic(.medium)
                    store.notify("Everything erased")
                }
            } message: {
                Text("Deletes your custom themes, imported wallpapers, collections, icon sets, widget designs, favorites, recent themes and preferences. Images saved to Photos are kept, and widgets on your Home Screen return to the default design. This can't be undone.")
            }
        }
    }
}

// MARK: Rows

/// Title, card of rows, optional footnote.
struct SettingsSection<Content: View>: View {
    let title: String
    var footer: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: BK.gap) {
            SectionHeader(title: title)
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, 16)
                .card(padding: 0)
            if let footer {
                Text(footer).font(.footnote).foregroundStyle(BK.secondary).padding(.horizontal, 16)
            }
        }
    }
}

struct SettingsHairline: View {
    var body: some View {
        Rectangle().fill(BK.line).frame(height: 1).accessibilityHidden(true)
    }
}

private extension View {
    func settingsRow() -> some View {
        font(.bkBody)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(.rect)
    }
}

private struct SettingsLink<Destination: View>: View {
    let title: String
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack {
                Text(title).foregroundStyle(BK.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold)).foregroundStyle(BK.secondary)
                    .accessibilityHidden(true)
            }
            .settingsRow()
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsPicker<Value: Hashable, Options: View>: View {
    @Environment(Store.self) private var store
    let title: String
    let path: WritableKeyPath<AppData, Value>
    @ViewBuilder let options: () -> Options

    var body: some View {
        HStack(spacing: 12) {
            // The picker carries the same label for VoiceOver.
            Text(title).foregroundStyle(BK.primary).accessibilityHidden(true)
            Spacer(minLength: 0)
            Picker(title, selection: store.binding(path), content: options)
                .labelsHidden()
                .fixedSize()
                .tint(BK.secondary)
        }
        .settingsRow()
        .onChange(of: store.data[keyPath: path]) { store.haptic() }
    }
}

private struct SettingsToggle: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.bkBody).foregroundStyle(BK.primary)
                Text(detail).font(.footnote).foregroundStyle(BK.secondary)
            }
        }
        // Not the accent: a white one hides the knob and a black one hides the track.
        .tint(BK.secondary)
        .padding(.vertical, 12)
    }
}
