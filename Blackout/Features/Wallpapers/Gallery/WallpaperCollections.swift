import SwiftUI

extension Store {
    func createWallpaperCollection(named name: String, containing wallpaperIDs: [String] = []) {
        update { $0.wallpaperCollections.insert(WallpaperCollection(name: name, wallpaperIDs: wallpaperIDs), at: 0) }
        haptic()
    }

    func toggleWallpaper(_ wallpaperID: String, inCollection collectionID: String) {
        update { data in
            guard let index = data.wallpaperCollections.firstIndex(where: { $0.id == collectionID }) else { return }
            if data.wallpaperCollections[index].wallpaperIDs.contains(wallpaperID) {
                data.wallpaperCollections[index].wallpaperIDs.removeAll { $0 == wallpaperID }
            } else {
                data.wallpaperCollections[index].wallpaperIDs.append(wallpaperID)
            }
        }
        haptic()
    }
}

private extension WallpaperCollection {
    var countText: String { wallpaperIDs.count == 1 ? "1 wallpaper" : "\(wallpaperIDs.count) wallpapers" }
}

// MARK: All collections

struct WallpaperCollectionsView: View {
    @Environment(Store.self) private var store
    @State private var isCreating = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: BK.gap) {
                if store.data.wallpaperCollections.isEmpty {
                    EmptyState(symbol: "folder", title: "No collections yet",
                               message: "Group wallpapers you like so they are easy to find.")
                    Button("Create a collection") { isCreating = true }
                        .buttonStyle(PrimaryButtonStyle())
                }
                ForEach(store.data.wallpaperCollections) { collection in
                    NavigationLink(value: GalleryRoute.collection(collection.id)) {
                        WallpaperStripCard(title: collection.name, detail: collection.countText,
                                           wallpapers: collection.wallpaperIDs.compactMap { store.wallpaper($0) })
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("\(collection.name), \(collection.countText)")
                }
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 8).padding(.bottom, BK.section)
        }
        .navigationTitle("Your collections")
        .screenBackground()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New") { isCreating = true }.accessibilityLabel("New collection")
            }
        }
        .sheet(isPresented: $isCreating) {
            CollectionNameSheet(title: "New collection", buttonTitle: "Create") { name in
                store.createWallpaperCollection(named: name)
                store.notify("Collection created")
            }
        }
    }
}

// MARK: One collection

struct WallpaperCollectionView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let collectionID: String

    @State private var isPicking = false
    @State private var isRenaming = false
    @State private var isDeleting = false

    private var collection: WallpaperCollection? {
        store.data.wallpaperCollections.first { $0.id == collectionID }
    }

    var body: some View {
        ZStack {
            BK.background.ignoresSafeArea()
            if let collection { content(collection) }
        }
        // Covers deleting it here and erasing all data from Settings.
        .onChange(of: collection == nil) { _, isGone in
            if isGone { dismiss() }
        }
    }

    private func content(_ collection: WallpaperCollection) -> some View {
        ScrollView {
            WallpaperGrid(wallpapers: collection.wallpaperIDs.compactMap { store.wallpaper($0) },
                          empty: EmptyState(symbol: "rectangle.portrait.on.rectangle.portrait", title: "Nothing here yet",
                                            message: "Tap Add to choose wallpapers for this collection."),
                          collectionID: collectionID)
                .padding(.horizontal, BK.margin)
                .padding(.top, 8).padding(.bottom, BK.section)
        }
        .navigationTitle(collection.name)
        .screenBackground()
        .toolbar { barItems }
        .sheet(isPresented: $isPicking) { WallpaperPickerSheet(collection: collection) }
        .sheet(isPresented: $isRenaming) {
            CollectionNameSheet(title: "Rename collection", buttonTitle: "Save", initialName: collection.name, onSave: { rename($0) })
        }
        .confirmationDialog("Delete “\(collection.name)”?", isPresented: $isDeleting, titleVisibility: .visible) {
            Button("Delete collection", role: .destructive, action: delete)
        } message: {
            Text("The wallpapers stay in your gallery.")
        }
    }

    @ToolbarContentBuilder
    private var barItems: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Add") { isPicking = true }.accessibilityLabel("Add or remove wallpapers")
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button { isRenaming = true } label: { Label("Rename", systemImage: "pencil") }
                Button(role: .destructive) { isDeleting = true } label: { Label("Delete collection", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Collection options")
        }
    }

    private func rename(_ name: String) {
        store.update { data in
            guard let index = data.wallpaperCollections.firstIndex(where: { $0.id == collectionID }) else { return }
            data.wallpaperCollections[index].name = name
        }
        store.haptic()
        store.notify("Collection renamed")
    }

    private func delete() {
        store.update { data in data.wallpaperCollections.removeAll { $0.id == collectionID } }
        store.haptic()
        store.notify("Collection deleted")
    }
}

// MARK: Choosing wallpapers

private struct WallpaperPickerSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let collection: WallpaperCollection
    @State private var selection: Set<String>

    init(collection: WallpaperCollection) {
        self.collection = collection
        _selection = State(initialValue: Set(collection.wallpaperIDs))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: BK.gap), count: 3), spacing: BK.gap) {
                    ForEach(store.allWallpapers) { cell($0) }
                }
                .padding(BK.margin)
            }
            .navigationTitle("Choose wallpapers")
            .navigationBarTitleDisplayMode(.inline)
            .screenBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: save) }
            }
        }
        .presentationBackground(BK.background)
    }

    private func cell(_ wallpaper: Wallpaper) -> some View {
        let isSelected = selection.contains(wallpaper.id)
        return Button {
            selection.formSymmetricDifference([wallpaper.id])
            store.haptic()
        } label: {
            GalleryPhoneImage(wallpaper: wallpaper, maxPixel: 700)
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: BK.smallRadius, style: .continuous).strokeBorder(.white, lineWidth: 2)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(isSelected ? Color.black : Color.white, Color.white)
                        .padding(8)
                }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(wallpaper.name), \(wallpaper.category.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func save() {
        // Keeps the existing order and adds new picks at the end.
        let kept = collection.wallpaperIDs.filter { selection.contains($0) }
        let added = store.allWallpapers.map(\.id).filter { selection.contains($0) && !kept.contains($0) }
        store.update { data in
            guard let index = data.wallpaperCollections.firstIndex(where: { $0.id == collection.id }) else { return }
            data.wallpaperCollections[index].wallpaperIDs = kept + added
        }
        store.haptic()
        store.notify("Collection updated")
        dismiss()
    }
}

/// Puts one wallpaper in or out of the user's collections.
struct AddToCollectionSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let wallpaper: Wallpaper

    var body: some View {
        NavigationStack {
            List {
                Section {
                    CollectionNameField(buttonTitle: "Create") { name in
                        store.createWallpaperCollection(named: name, containing: [wallpaper.id])
                    }
                    // A fresh, empty field after each new collection.
                    .id(store.data.wallpaperCollections.count)
                } header: {
                    Text("New collection")
                } footer: {
                    Text("\(wallpaper.name) is added to it straight away.")
                }
                .listRowBackground(BK.surface)

                if !store.data.wallpaperCollections.isEmpty {
                    Section("Your collections") {
                        ForEach(store.data.wallpaperCollections) { row($0) }
                    }
                    .listRowBackground(BK.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Add to collection")
            .navigationBarTitleDisplayMode(.inline)
            .screenBackground()
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(BK.background)
    }

    private func row(_ collection: WallpaperCollection) -> some View {
        let isMember = collection.wallpaperIDs.contains(wallpaper.id)
        return Button { store.toggleWallpaper(wallpaper.id, inCollection: collection.id) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(collection.name).font(.bkHeadline).foregroundStyle(BK.primary)
                    Text(collection.countText).font(.bkBody).foregroundStyle(BK.secondary)
                }
                Spacer()
                Image(systemName: isMember ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isMember ? BK.primary : BK.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isMember ? .isSelected : [])
    }
}

// MARK: Naming

private struct CollectionNameField: View {
    static let maxLength = 40

    let buttonTitle: String
    let autofocus: Bool
    let onSave: (String) -> Void
    @State private var name: String
    @FocusState private var isFocused: Bool

    init(buttonTitle: String, initialName: String = "", autofocus: Bool = false, onSave: @escaping (String) -> Void) {
        self.buttonTitle = buttonTitle
        self.autofocus = autofocus
        self.onSave = onSave
        _name = State(initialValue: initialName)
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        HStack(spacing: 12) {
            TextField("Collection name", text: $name)
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit(save)
                .frame(minHeight: 44)
            // Borderless keeps the list row itself from triggering the button.
            Button(buttonTitle, action: save)
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
                .disabled(trimmed.isEmpty)
        }
        .onChange(of: name) { _, new in
            if new.count > Self.maxLength { name = String(new.prefix(Self.maxLength)) }
        }
        .onAppear { if autofocus { isFocused = true } }
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        onSave(String(trimmed.prefix(Self.maxLength)))
    }
}

private struct CollectionNameSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let buttonTitle: String
    var initialName = ""
    let onSave: (String) -> Void

    var body: some View {
        NavigationStack {
            List {
                CollectionNameField(buttonTitle: buttonTitle, initialName: initialName, autofocus: true) { name in
                    onSave(name)
                    dismiss()
                }
                .listRowBackground(BK.surface)
            }
            .scrollContentBackground(.hidden)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .screenBackground()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium])
        .presentationBackground(BK.background)
    }
}
