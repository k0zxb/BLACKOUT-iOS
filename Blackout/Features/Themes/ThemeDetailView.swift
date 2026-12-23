import SwiftUI

struct ThemeDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let theme: Theme
    @State private var draft: Theme? = nil
    @State private var isConfirmingDelete = false

    /// Pushed with a snapshot; the store has the latest edits.
    private var current: Theme { store.theme(theme.id) ?? theme }

    var body: some View {
        ScrollView {
            VStack(spacing: BK.section) {
                ThemePreview(theme: current).frame(width: 220)
                apply
                specs
                actions
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, BK.margin)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .screenBackground()
        .navigationTitle(current.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { favoriteButton }
        }
        .sheet(item: $draft) { ThemeEditor(theme: $0, isNew: $0.id != theme.id) }
        // Also covers a theme deleted from another tab while this screen is open.
        .onChange(of: store.theme(theme.id) == nil) { _, isGone in
            if isGone { dismiss() }
        }
    }

    private var favoriteButton: some View {
        let isFavorite = store.data.favoriteThemeIDs.contains(theme.id)
        return Button {
            store.toggleFavoriteTheme(theme.id)
        } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
        }
        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
    }

    private var apply: some View {
        VStack(spacing: 12) {
            if store.isApplied(current) {
                Button {} label: { Label("Applied", systemImage: "checkmark") }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(true)
                    .accessibilityIdentifier("themes.apply")
            } else {
                Button("Apply theme") {
                    store.apply(current)
                    store.notify("\(current.name) applied")
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("themes.apply")
            }
            Text("Applying restyles BLACKOUT and your BLACKOUT widgets. Add the wallpaper and icons to your iPhone from the Wallpapers and Icons tabs.")
                .font(.bkBody).foregroundStyle(BK.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var specs: some View {
        VStack(spacing: 4) {
            SpecRow(label: "Accent", value: current.accentHex)
            Divider().overlay(BK.line)
            SpecRow(label: "Wallpaper", value: store.themeWallpaper(current).name)
            Divider().overlay(BK.line)
            SpecRow(label: "Icons", value: store.iconSet(current.iconPackID).name)
            Divider().overlay(BK.line)
            SpecRow(label: "Typeface", value: current.typeface.title)
        }
        .card()
    }

    private var actions: some View {
        VStack(spacing: BK.gap) {
            if current.isCustom {
                Button("Edit theme") {
                    store.haptic()
                    draft = current
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            Button("Duplicate as new") {
                store.haptic()
                draft = current.duplicate(named: "\(current.name) copy")
            }
            .buttonStyle(SecondaryButtonStyle())
            if current.isCustom { deleteButton }
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            isConfirmingDelete = true
        } label: {
            Text("Delete theme").font(.bkHeadline).foregroundStyle(.red)
                .frame(maxWidth: .infinity, minHeight: 52)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .confirmationDialog("Delete \(current.name)?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete theme", role: .destructive) {
                let name = current.name
                store.deleteCustomTheme(theme.id)
                store.notify("\(name) deleted")
            }
        } message: {
            Text(store.data.activeThemeID == theme.id
                 ? "This can't be undone. BLACKOUT and your widgets will switch to \(Theme.builtIn[0].name)."
                 : "This can't be undone.")
        }
    }
}
