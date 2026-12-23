import SwiftUI

/// One icon: save and share, plus its own symbol and look when the set is a collection.
struct IconDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let setID: String
    let app: IconApp
    let isEditable: Bool
    /// Receives the id of the copy made from a built-in pack.
    let onDuplicate: (String) -> Void
    @State private var isResetting = false

    private var icon: Binding<IconOverride> {
        Binding(
            get: { store.iconSet(setID).resolved(app) },
            set: { newValue in
                var collection = store.iconSet(setID)
                collection.overrides[app.id] = newValue
                store.saveIconCollection(collection)
            }
        )
    }

    private var isCustomised: Bool { store.iconSet(setID).overrides[app.id] != nil }

    var body: some View {
        IconEditorSheet(title: app.name) {
            IconTile(symbol: icon.wrappedValue.symbol, style: icon.wrappedValue.style, size: 96)
        } controls: {
            if isEditable {
                symbols
                IconStyleControls(style: icon.style)
                if isCustomised { resetButton }
            }
            export
        }
    }

    private var symbols: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Symbol").font(.bkBody).foregroundStyle(BK.primary)
            HStack(spacing: 12) {
                ForEach(Array(app.symbols.enumerated()), id: \.offset) { index, symbol in
                    let isSelected = icon.wrappedValue.symbol == symbol
                    Button {
                        icon.wrappedValue.symbol = symbol
                        store.haptic()
                    } label: {
                        IconTile(symbol: symbol, style: icon.wrappedValue.style, size: 60)
                            .padding(5)
                            .overlay {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(.white, lineWidth: 1.5)
                                }
                            }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Symbol \(index + 1) of \(app.symbols.count)")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .card()
    }

    private var resetButton: some View {
        Button("Reset to collection style") { isResetting = true }
            .buttonStyle(SecondaryButtonStyle())
            .confirmationDialog("Reset \(app.name)?", isPresented: $isResetting, titleVisibility: .visible) {
                Button("Reset icon", role: .destructive) {
                    var collection = store.iconSet(setID)
                    collection.overrides[app.id] = nil
                    store.saveIconCollection(collection)
                    store.haptic()
                }
            } message: {
                Text("Its own symbol and look will be removed.")
            }
    }

    private var export: some View {
        VStack(spacing: BK.gap) {
            IconSaveButton(title: "Save to Photos", icons: [icon.wrappedValue])
            ShareLink("Share", item: IconPNG(name: app.name, icon: icon.wrappedValue),
                      preview: SharePreview("\(app.name) icon"))
                .buttonStyle(SecondaryButtonStyle())
            if !isEditable {
                Button("Duplicate pack to edit") {
                    onDuplicate(store.duplicateIconSet(setID))
                    dismiss()
                }
                .buttonStyle(SecondaryButtonStyle())
                Text("Built-in packs can't be changed. A copy can.")
                    .font(.footnote).foregroundStyle(BK.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

/// The base style of a collection.
struct IconStyleEditor: View {
    @Environment(Store.self) private var store
    let setID: String

    private var style: Binding<IconStyle> {
        Binding(
            get: { store.iconSet(setID).style },
            set: { newValue in
                var collection = store.iconSet(setID)
                collection.style = newValue
                store.saveIconCollection(collection)
            }
        )
    }

    var body: some View {
        IconEditorSheet(title: "Style") {
            HStack(spacing: 14) {
                ForEach(IconApp.all.prefix(4)) { app in
                    IconTile(symbol: app.symbols[0], style: style.wrappedValue, size: 60)
                }
            }
        } controls: {
            IconStyleControls(style: style)
            if !store.iconSet(setID).overrides.isEmpty {
                Text("Icons you customized keep their own look.")
                    .font(.footnote).foregroundStyle(BK.secondary)
            }
        }
    }
}

/// Sheet with a preview that stays in view while its controls scroll. Changes save as they are made.
private struct IconEditorSheet<Preview: View, Controls: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @ViewBuilder let preview: Preview
    @ViewBuilder let controls: Controls

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                IconStage { preview }
                    .padding(.horizontal, BK.margin)
                    .padding(.vertical, 12)
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) { controls }
                        .padding(.horizontal, BK.margin)
                        .padding(.top, 8)
                        .padding(.bottom, 32)
                }
            }
            .screenBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

private struct IconStyleControls: View {
    private static let defaultBorder = "#4A4A4A"
    @Binding var style: IconStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HexPicker(title: "Glyph", hex: $style.foregroundHex)
            HexPicker(title: "Background", hex: $style.backgroundHex)
            borderControls
            weight
            size
        }
        .card()
    }

    @ViewBuilder
    private var borderControls: some View {
        Toggle(isOn: Binding(get: { style.borderHex != nil },
                             set: { style.borderHex = $0 ? Self.defaultBorder : nil })) {
            Text("Border").font(.bkBody).foregroundStyle(BK.primary)
        }
        .tint(BK.secondary)
        if style.borderHex != nil {
            HexPicker(title: "Border line",
                      hex: Binding(get: { style.borderHex ?? Self.defaultBorder }, set: { style.borderHex = $0 }))
        }
    }

    private var weight: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Weight").font(.bkBody).foregroundStyle(BK.primary)
            Picker("Weight", selection: $style.weight) {
                ForEach(IconWeight.allCases) { Text($0.rawValue.capitalized).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    private var size: some View {
        let percent = "\(Int((style.scale * 100).rounded()))%"
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Glyph size").font(.bkBody).foregroundStyle(BK.primary)
                Spacer()
                Text(percent).font(.bkLabel).foregroundStyle(BK.secondary)
            }
            .accessibilityHidden(true)
            Slider(value: $style.scale, in: 0.3...0.6) { Text("Glyph size") }
                .accessibilityValue(percent)
        }
    }
}
