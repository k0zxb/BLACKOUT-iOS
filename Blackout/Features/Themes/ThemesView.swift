import SwiftUI

private enum ThemeFilter: String, CaseIterable, Identifiable {
    case all, favorites, mine

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct ThemesView: View {
    @Environment(Store.self) private var store
    @State private var filter = ThemeFilter.all
    @State private var draft: Theme? = nil

    private var themes: [Theme] {
        switch filter {
        case .all: store.allThemes
        case .favorites: store.allThemes.filter { store.data.favoriteThemeIDs.contains($0.id) }
        case .mine: store.data.customThemes
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: BK.section) {
                    VStack(spacing: BK.gap) {
                        ActiveThemeCard(theme: store.activeTheme)
                        if store.data.accentHex != store.activeTheme.accentHex { saveSetupCard }
                    }
                    library
                }
                .padding(.horizontal, BK.margin)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .screenBackground()
            .navigationTitle("Themes")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        store.haptic()
                        draft = Theme.builtIn[0].duplicate(named: "")
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create theme")
                    .accessibilityIdentifier("themes.create")
                }
            }
            .navigationDestination(for: Theme.self) { ThemeDetailView(theme: $0) }
            .sheet(item: $draft) { ThemeEditor(theme: $0, isNew: true) }
        }
    }

    private var saveSetupCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your accent no longer matches \(store.activeTheme.name). Save the current setup to keep it as a theme.")
                .font(.bkBody).foregroundStyle(BK.secondary)
            Button("Save as new theme") {
                store.haptic()
                draft = store.currentSetup
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .card()
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ThemeFilter.allCases) { option in
                        Chip(title: option.title, isSelected: filter == option) {
                            store.haptic()
                            filter = option
                        }
                    }
                }
            }
            if themes.isEmpty {
                emptyState
            } else {
                grid
            }
        }
        .motion(value: filter)
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: 2), spacing: 28) {
            ForEach(themes) { theme in
                NavigationLink(value: theme) { ThemeCell(theme: theme) }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("\(theme.name), \(theme.detail)")
                    .accessibilityValue(theme.id == store.data.activeThemeID ? "Active" : "")
                    .accessibilityIdentifier("themes.cell.\(theme.id)")
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if filter == .favorites {
            EmptyState(symbol: "heart", title: "No favorites yet", message: "Open a theme and tap the heart to keep it here.")
        } else {
            EmptyState(symbol: "circle.lefthalf.filled", title: "No themes of your own", message: "Tap the plus button to create one.")
        }
    }
}

private struct ActiveThemeCard: View {
    @Environment(Store.self) private var store
    let theme: Theme

    var body: some View {
        NavigationLink(value: theme) {
            HStack(alignment: .top, spacing: 20) {
                ThemePreview(theme: theme).frame(width: 132)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Active").font(.bkLabel).foregroundStyle(store.accent)
                    Text(theme.name).font(.system(.title2, weight: .semibold)).foregroundStyle(BK.primary)
                    Text(theme.detail).font(.bkBody).foregroundStyle(BK.secondary)
                }
                .multilineTextAlignment(.leading)
                .padding(.top, 8)
                Spacer(minLength: 0)
            }
            .card()
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Active theme: \(theme.name), \(theme.detail)")
    }
}

private struct ThemeCell: View {
    @Environment(Store.self) private var store
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ThemePreview(theme: theme)
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(theme.name).font(.bkHeadline).foregroundStyle(BK.primary)
                    Text(theme.detail).font(.bkBody).foregroundStyle(BK.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if theme.id == store.data.activeThemeID {
                    Image(systemName: "checkmark").font(.bkBody.weight(.semibold)).foregroundStyle(store.accent)
                }
            }
        }
    }
}
