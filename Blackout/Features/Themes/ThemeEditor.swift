import SwiftUI

/// Sheet for creating, duplicating and editing a theme. Nothing is stored until Save.
struct ThemeEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let original: Theme
    let isNew: Bool
    @State private var draft: Theme
    @State private var isConfirmingDiscard = false

    init(theme: Theme, isNew: Bool) {
        original = theme
        self.isNew = isNew
        _draft = State(initialValue: theme)
    }

    private var name: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hasChanges: Bool { draft != original }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                Divider().overlay(BK.line)
                ScrollView {
                    VStack(alignment: .leading, spacing: BK.section) {
                        HexPicker(title: "Accent", hex: $draft.accentHex)
                        wallpapers
                        iconSets
                        typeface
                    }
                    .padding(.horizontal, BK.margin)
                    .padding(.vertical, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .screenBackground()
            .navigationTitle(isNew ? "New theme" : "Edit theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { cancelButton }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(name.isEmpty || !(isNew || hasChanges))
                }
            }
        }
        .interactiveDismissDisabled(hasChanges)
    }

    private var cancelButton: some View {
        Button("Cancel") {
            if hasChanges { isConfirmingDiscard = true } else { dismiss() }
        }
        .confirmationDialog("Discard your changes?", isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
            Button("Discard changes", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
    }

    /// Stays put while the options scroll, so every change is visible.
    private var header: some View {
        HStack(alignment: .top, spacing: 20) {
            ThemePreview(theme: draft).frame(width: 96)
            VStack(alignment: .leading, spacing: 12) {
                TextField("Name", text: $draft.name, prompt: Text("Theme name"))
                    .font(.bkHeadline).foregroundStyle(BK.primary)
                    .submitLabel(.done)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(BK.raised, in: .rect(cornerRadius: BK.smallRadius, style: .continuous))
                    .onChange(of: draft.name) { _, new in
                        if new.count > Theme.maxNameLength { draft.name = String(new.prefix(Theme.maxNameLength)) }
                    }
                if isNew { currentSetupButton }
            }
        }
        .padding(.horizontal, BK.margin)
        .padding(.vertical, 16)
    }

    /// The current setup under this draft's identity and name.
    private var draftFromSetup: Theme {
        var setup = store.currentSetup
        setup.id = draft.id
        setup.name = draft.name
        return setup
    }

    private var currentSetupButton: some View {
        Button {
            store.haptic()
            draft = draftFromSetup
        } label: {
            Text("Start from current setup").font(.bkBody.weight(.medium)).padding(.horizontal, 12)
        }
        .buttonStyle(SecondaryButtonStyle())
        .disabled(draft == draftFromSetup)
    }

    private var wallpapers: some View {
        let selected = store.themeWallpaper(draft)
        return ThemeEditorRow(title: "Wallpaper", value: selected.name) {
            ForEach(store.allWallpapers) { wallpaper in
                ThemeEditorOption(title: wallpaper.name, isSelected: wallpaper.id == selected.id) {
                    store.haptic()
                    draft.wallpaperID = wallpaper.id
                } content: {
                    WallpaperImage(wallpaper: wallpaper, maxPixel: 420).frame(width: 64, height: 138)
                }
            }
        }
    }

    private var iconSets: some View {
        let selected = store.iconSet(draft.iconPackID)
        let sets = store.data.iconCollections + IconPack.all.map { store.iconSet($0.id) }
        return ThemeEditorRow(title: "Icons", value: selected.name) {
            ForEach(sets) { set in
                let icon = set.resolved(IconApp.all[0])
                ThemeEditorOption(title: set.name, isSelected: set.id == selected.id) {
                    store.haptic()
                    draft.iconPackID = set.id
                } content: {
                    IconTile(symbol: icon.symbol, style: icon.style, size: 64)
                }
            }
        }
    }

    private var typeface: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Typeface").font(.bkBody).foregroundStyle(BK.primary)
            Picker("Typeface", selection: $draft.typeface) {
                ForEach(Typeface.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    private func save() {
        var theme = draft
        theme.name = name
        // Saving the setup already in use makes it the active theme, without touching widget designs.
        let isCurrentSetup = isNew
            && store.data.accentHex != store.activeTheme.accentHex
            && theme.accentHex == store.data.accentHex
            && theme.wallpaperID == store.currentWallpaper.id
            && theme.iconPackID == store.activeIconSet.id
        store.saveCustomTheme(theme)
        if isCurrentSetup {
            store.update {
                $0.activeThemeID = theme.id
                $0.recentThemeIDs = Array(([theme.id] + $0.recentThemeIDs).prefix(6))
            }
        }
        store.haptic()
        store.notify("\(theme.name) saved")
        dismiss()
    }
}

/// Title, chosen value and a horizontal strip of options.
private struct ThemeEditorRow<Content: View>: View {
    let title: String
    let value: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.bkBody).foregroundStyle(BK.primary)
                Spacer(minLength: 16)
                Text(value).font(.bkLabel).foregroundStyle(BK.secondary)
            }
            .accessibilityElement(children: .combine)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 8) { content }
            }
        }
    }
}

private struct ThemeEditorOption<Content: View>: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                content
                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                    .padding(4)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(isSelected ? Color.white : .clear, lineWidth: 1.5)
                    }
                Text(title).font(.caption).foregroundStyle(isSelected ? BK.primary : BK.secondary).lineLimit(1)
            }
            .frame(width: 76)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
