import SwiftUI

/// Every icon of one pack or collection over the current wallpaper, with its actions.
struct IconSetView: View {
    @Environment(Store.self) private var store
    let setID: String
    @Binding var path: [String]
    @State private var selectedApp: IconApp? = nil
    @State private var isEditingStyle = false
    /// Copy made inside the icon sheet, pushed once the sheet has closed.
    @State private var duplicateID: String? = nil

    private var iconSet: IconCollection { store.iconSet(setID) }
    private var isCollection: Bool { store.data.iconCollections.contains { $0.id == setID } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                IconStage { grid }
                Text(isCollection ? "Tap an icon to customize, save or share it." : "Tap an icon to save or share it.")
                    .font(.bkBody).foregroundStyle(BK.secondary)
                actions
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .screenBackground()
        .navigationTitle(iconSet.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedApp, onDismiss: openDuplicate) { app in
            IconDetailView(setID: setID, app: app, isEditable: isCollection) { duplicateID = $0 }
        }
        .sheet(isPresented: $isEditingStyle) { IconStyleEditor(setID: setID) }
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 20) {
            ForEach(IconApp.all) { app in
                let icon = iconSet.resolved(app)
                Button {
                    store.haptic()
                    selectedApp = app
                } label: {
                    VStack(spacing: 6) {
                        IconTile(symbol: icon.symbol, style: icon.style, size: 58)
                        Text(app.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white)
                            .shadow(color: .black, radius: 2)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(app.name)
                .accessibilityHint(isCollection ? "Customize, save or share" : "Save or share")
            }
        }
    }

    private var actions: some View {
        let isActive = store.activeIconSet.id == setID
        return VStack(spacing: BK.gap) {
            Button(isActive ? "In use" : "Use this set") {
                store.update { $0.iconPackID = setID }
                store.haptic(.medium)
                store.notify("Using \(iconSet.name)")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isActive)

            if isCollection {
                Button("Edit style") { isEditingStyle = true }
                    .buttonStyle(SecondaryButtonStyle())
            } else {
                Button("Duplicate to edit") { path.append(store.duplicateIconSet(setID)) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            IconSaveButton(title: "Save all \(IconApp.all.count) to Photos", icons: IconApp.all.map(iconSet.resolved))
            IconGuideButton()

            Text("Using a set changes the icons shown in BLACKOUT. Your Home Screen changes when you add the saved icons with Shortcuts.")
                .font(.footnote).foregroundStyle(BK.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
        }
    }

    private func openDuplicate() {
        guard let id = duplicateID else { return }
        duplicateID = nil
        path.append(id)
    }
}

/// Shows icons over the current wallpaper.
struct IconStage<Content: View>: View {
    @Environment(Store.self) private var store
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.vertical, 24)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background {
                WallpaperImage(wallpaper: store.currentWallpaper, maxPixel: 1200)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .clipShape(.rect(cornerRadius: BK.radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: BK.radius, style: .continuous)
                    .strokeBorder(BK.line, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}
