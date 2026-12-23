import SwiftUI
import WidgetKit

/// Every edit is written at once; only the widget reload waits for a pause in editing.
struct WidgetEditorView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var design: WidgetDesign
    @State private var isMedium = false
    @State private var needsReload = false

    init(kind: WidgetKind) {
        _design = State(initialValue: .load(kind))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BK.section) {
                preview
                if design.kind == .text { WidgetTextField(text: $design.text) }
                WidgetTypefacePicker(typeface: $design.typeface)
                colors
                Text("Changes save automatically. Widgets already on your Home Screen update shortly after.")
                    .font(.footnote).foregroundStyle(BK.secondary)
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle(design.kind.title)
        .navigationBarTitleDisplayMode(.inline)
        // A theme applied from another tab may have restyled this widget.
        .onAppear { design = .load(design.kind) }
        .onChange(of: design) { save() }
        .task(id: design) {
            try? await Task.sleep(for: .milliseconds(500))
            if !Task.isCancelled { reloadIfNeeded() }
        }
        .onDisappear(perform: reloadIfNeeded)
        .onChange(of: scenePhase) { reloadIfNeeded() }
    }

    private var preview: some View {
        VStack(spacing: 20) {
            WidgetPreview(design: design, isMedium: isMedium)
                .frame(maxWidth: isMedium ? 364 : 170)
                .frame(maxWidth: .infinity, minHeight: 170)
            Picker("Preview size", selection: $isMedium) {
                Text("Small").tag(false)
                Text("Medium").tag(true)
            }
            .pickerStyle(.segmented)
        }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 20) {
            HexPicker(title: "Accent", hex: $design.accentHex)
            if !design.isAccentVisible {
                Text("This accent is too close to the background to see, so the widget uses its text color instead.")
                    .font(.footnote).foregroundStyle(BK.secondary)
            }
            Divider().overlay(BK.line)
            HexPicker(title: "Background", hex: $design.backgroundHex)
        }
        .card()
    }

    private func save() {
        if design.text.count > WidgetDesign.maxTextLength {
            // Changing the design calls save() again with the shortened text.
            design.text = String(design.text.prefix(WidgetDesign.maxTextLength))
            return
        }
        design.save()
        needsReload = true
    }

    private func reloadIfNeeded() {
        guard needsReload else { return }
        needsReload = false
        WidgetCenter.shared.reloadTimelines(ofKind: design.kind.widgetKind)
    }
}

private struct WidgetTextField: View {
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Text").font(.bkBody).foregroundStyle(BK.primary)
                Spacer()
                Text("\(text.count)/\(WidgetDesign.maxTextLength)").font(.bkLabel).foregroundStyle(BK.secondary)
                    .accessibilityLabel("\(text.count) of \(WidgetDesign.maxTextLength) characters")
            }
            TextField("Your text", text: $text)
                .font(.body)
                .submitLabel(.done)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(BK.raised, in: .rect(cornerRadius: BK.smallRadius, style: .continuous))
        }
        .card()
    }
}

private struct WidgetTypefacePicker: View {
    @Environment(Store.self) private var store
    @Binding var typeface: Typeface

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Typeface").font(.bkBody).foregroundStyle(BK.primary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Typeface.allCases) { option in
                        Chip(title: option.title, isSelected: option == typeface) {
                            typeface = option
                            store.haptic()
                        }
                        .fontDesign(option.design)
                    }
                }
            }
        }
        .card()
    }
}
