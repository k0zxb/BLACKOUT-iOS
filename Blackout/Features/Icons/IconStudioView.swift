import SwiftUI

extension Store {
    /// Copies a pack or collection into a new editable collection and returns its id.
    func duplicateIconSet(_ id: String) -> String {
        let source = iconSet(id)
        let copy = IconCollection(name: "\(source.name) copy", style: source.style, overrides: source.overrides)
        saveIconCollection(copy)
        haptic()
        notify("Created \(copy.name)")
        return copy.id
    }
}

/// Icons tab: built-in packs, the user's collections and the way to the install guide.
struct IconStudioView: View {
    @Environment(Store.self) private var store
    /// Ids of pushed icon sets.
    @State private var path: [String] = []
    @State private var isNaming = false
    @State private var newName = ""

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: BK.section) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Pick a set, save it to Photos, then add the icons with the Shortcuts app.")
                            .font(.bkBody).foregroundStyle(BK.secondary)
                        IconGuideButton()
                    }
                    packs
                    collections
                }
                .padding(.horizontal, BK.margin)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .screenBackground()
            .navigationTitle("Icons")
            .navigationDestination(for: String.self) { IconSetView(setID: $0, path: $path) }
            .alert("New collection", isPresented: $isNaming) {
                TextField("Name", text: $newName)
                Button("Create", action: create)
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var packs: some View {
        VStack(alignment: .leading, spacing: BK.gap) {
            SectionHeader(title: "Packs")
            ForEach(IconPack.all) { pack in
                NavigationLink(value: pack.id) {
                    IconSetCard(iconSet: store.iconSet(pack.id), detail: pack.detail)
                }
                .buttonStyle(PressableStyle())
                .accessibilityIdentifier("icons.pack.\(pack.id)")
            }
        }
    }

    private var collections: some View {
        VStack(alignment: .leading, spacing: BK.gap) {
            SectionHeader(title: "Your collections", actionTitle: "New") {
                newName = ""
                isNaming = true
            }
            if store.data.iconCollections.isEmpty {
                EmptyState(symbol: "app.dashed", title: "No collections yet",
                           message: "Start a new one, or open a pack and duplicate it.")
                    .card()
            }
            ForEach(store.data.iconCollections) { IconCollectionRow(collection: $0) }
        }
        .motion(value: store.data.iconCollections.map(\.id))
    }

    private func create() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        let collection = IconCollection(name: name.isEmpty ? "My icons" : name, style: IconStyle())
        store.saveIconCollection(collection)
        store.haptic()
        path.append(collection.id)
    }
}

/// Sample tiles, name and state of one icon set.
private struct IconSetCard: View {
    @Environment(Store.self) private var store
    let iconSet: IconCollection
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                ForEach(IconApp.all.prefix(5)) { app in
                    let icon = iconSet.resolved(app)
                    IconTile(symbol: icon.symbol, style: icon.style, size: 48)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(iconSet.name).font(.bkHeadline).foregroundStyle(BK.primary).lineLimit(1)
                    if store.activeIconSet.id == iconSet.id {
                        Text("In use").font(.bkLabel).foregroundStyle(store.accent)
                    }
                }
                Text(detail).font(.bkBody).foregroundStyle(BK.secondary)
            }
            .multilineTextAlignment(.leading)
            // Room for the collection menu.
            .padding(.trailing, 44)
        }
        .card()
    }
}

private struct IconCollectionRow: View {
    @Environment(Store.self) private var store
    let collection: IconCollection
    @State private var isRenaming = false
    @State private var isDeleting = false
    @State private var newName = ""

    var body: some View {
        NavigationLink(value: collection.id) {
            IconSetCard(iconSet: collection, detail: collection.overrides.isEmpty
                        ? "One style for every icon" : "\(collection.overrides.count) customized")
        }
        .buttonStyle(PressableStyle())
        .overlay(alignment: .bottomTrailing) { menu.padding(8) }
        .alert("Rename collection", isPresented: $isRenaming) {
            TextField("Name", text: $newName)
            Button("Rename", action: rename)
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete \(collection.name)?", isPresented: $isDeleting, titleVisibility: .visible) {
            Button("Delete collection", role: .destructive) {
                store.deleteIconCollection(collection.id)
                store.haptic()
                store.notify("Collection deleted")
            }
        } message: {
            Text("Themes that use it will show the Ink pack instead. Icons already saved to Photos stay there.")
        }
    }

    private var menu: some View {
        Menu {
            Button("Rename") {
                newName = collection.name
                isRenaming = true
            }
            Button("Duplicate") { _ = store.duplicateIconSet(collection.id) }
            Button("Delete", role: .destructive) { isDeleting = true }
        } label: {
            Image(systemName: "ellipsis")
                .foregroundStyle(BK.secondary)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel("Options for \(collection.name)")
    }

    private func rename() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        var renamed = collection
        renamed.name = name
        store.saveIconCollection(renamed)
        store.haptic()
    }
}
