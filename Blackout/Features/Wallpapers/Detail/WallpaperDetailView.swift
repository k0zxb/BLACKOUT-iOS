import SwiftUI
import UIKit

private enum DetailPreviewMode: String, CaseIterable, Identifiable {
    case plain = "Plain"
    case lock = "Lock Screen"
    case home = "Home Screen"

    var id: String { rawValue }
}

/// Full-screen wallpaper preview. Present with `fullScreenCover`; it dismisses itself.
struct WallpaperDetailView: View {
    let wallpaper: Wallpaper

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mode = DetailPreviewMode.plain
    @State private var showsChrome = true
    @State private var isSaving = false
    @State private var showsSteps = false
    @State private var showsCollections = false
    @State private var confirmsDelete = false
    @State private var failure: PhotoSaver.Failure? = nil
    @State private var showsFailure = false
    @GestureState(resetTransaction: Transaction(animation: BK.spring)) private var pull: CGFloat = 0

    private var isFavorite: Bool { store.data.favoriteWallpaperIDs.contains(wallpaper.id) }
    private var isInUse: Bool { store.data.wallpaperID == wallpaper.id }

    var body: some View {
        ZStack {
            preview.offset(y: pull)
            if showsChrome {
                chrome.transition(.opacity)
            }
        }
        .motion(value: showsChrome)
        .background(Color.black.ignoresSafeArea())
        .overlay(alignment: .top) { ToastView(message: store.toast) }
        .statusBarHidden(!showsChrome && mode == .plain)
        .persistentSystemOverlays(showsChrome ? .automatic : .hidden)
        .accessibilityAction(.escape) { dismiss() }
        .sheet(isPresented: $showsSteps) { WallpaperSavedSheet() }
        .sheet(isPresented: $showsCollections) { AddToCollectionSheet(wallpaper: wallpaper) }
        .alert(isPresented: $showsFailure, error: failure) { failure in
            if case .denied = failure {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { failure in
            Text(failure.recoverySuggestion ?? "")
        }
    }

    // MARK: Preview

    private var preview: some View {
        ZStack {
            Color.black
                .overlay { WallpaperImage(wallpaper: wallpaper, maxPixel: 3000) } // imports are stored at up to 3000 px
                .clipped()
                .contentShape(.rect)
                .onTapGesture { showsChrome.toggle() }
                .gesture(pullToDismiss)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(wallpaper.name) wallpaper")
                .accessibilityHint(showsChrome ? "Hides the controls" : "Shows the controls")
                .accessibilityAddTraits([.isImage, .isButton])
                .accessibilityAction { showsChrome.toggle() }
                .ignoresSafeArea()
            Group {
                switch mode {
                case .plain: EmptyView()
                case .lock: DetailLockScreen()
                case .home: DetailHomeScreen(icons: store.activeIconSet)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private var pullToDismiss: some Gesture {
        DragGesture(minimumDistance: 16)
            .updating($pull) { value, state, _ in
                state = reduceMotion || !store.data.animationsEnabled ? 0 : max(value.translation.height, 0)
            }
            .onEnded { value in
                if value.translation.height > 110, value.translation.height > abs(value.translation.width) { dismiss() }
            }
    }

    // MARK: Chrome

    private var chrome: some View {
        VStack(spacing: 0) {
            HStack {
                circleButton("xmark", label: "Close") { dismiss() }
                    .accessibilityIdentifier("detail.close")
                Spacer()
                circleButton(isFavorite ? "heart.fill" : "heart", label: "Favorite") {
                    store.toggleFavoriteWallpaper(wallpaper.id)
                }
                .accessibilityAddTraits(isFavorite ? .isSelected : [])
                .accessibilityIdentifier("detail.favorite")
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 4)
            Spacer()
            panel
        }
    }

    private func circleButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(BK.primary)
                .frame(width: 44, height: 44)
                .background(BK.background, in: .circle)
                .overlay { Circle().strokeBorder(BK.line, lineWidth: 1) }
                .contentShape(.circle)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }

    private var panel: some View {
        VStack(spacing: 14) {
            titleRow
            Picker("Preview", selection: $mode) {
                ForEach(DetailPreviewMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { mainButtons }
                VStack(spacing: 10) { mainButtons }
            }
        }
        .padding(.horizontal, BK.margin)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(BK.background, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) { BK.line.frame(height: 1) }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var titleRow: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(wallpaper.name).font(.bkHeadline).foregroundStyle(BK.primary)
                Text(wallpaper.category.title).font(.bkBody).foregroundStyle(BK.secondary)
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 12)
            if let url = WallpaperFiles.url(for: wallpaper) {
                ShareLink(item: url) { toolIcon("square.and.arrow.up") }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Share")
            }
            Button { showsCollections = true } label: { toolIcon("rectangle.stack.badge.plus") }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Add to collection")
            if wallpaper.isImported { deleteButton }
        }
    }

    private var deleteButton: some View {
        Button { confirmsDelete = true } label: { toolIcon("trash") }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Delete wallpaper")
            .confirmationDialog("Delete \(wallpaper.name)?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button("Delete wallpaper", role: .destructive) {
                    store.deleteImportedWallpaper(wallpaper.id)
                    store.haptic(.medium)
                    store.notify("Wallpaper deleted")
                    dismiss()
                }
            } message: {
                Text("This removes it from BLACKOUT and your collections. Photos is not affected.")
            }
    }

    private func toolIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 18))
            .foregroundStyle(BK.primary)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
    }

    @ViewBuilder
    private var mainButtons: some View {
        Button(action: save) { Text(isSaving ? "Saving…" : "Save to Photos").lineLimit(1).minimumScaleFactor(0.8) }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isSaving)
        Button {
            store.update { $0.wallpaperID = wallpaper.id }
            store.haptic()
            store.notify("Now used in BLACKOUT's previews")
        } label: {
            Text(isInUse ? "In use" : "Use in BLACKOUT").lineLimit(1).minimumScaleFactor(0.8)
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(isInUse)
        .accessibilityHint("Shows this wallpaper in BLACKOUT's previews. Your iPhone wallpaper doesn't change.")
        .accessibilityIdentifier("detail.use")
    }

    private func save() {
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                guard let data = WallpaperFiles.data(for: wallpaper) else {
                    throw PhotoSaver.Failure.failed("The image file couldn't be read.")
                }
                try await PhotoSaver.save(data)
                store.haptic()
                showsSteps = true
            } catch {
                failure = (error as? PhotoSaver.Failure) ?? PhotoSaver.Failure.failed(error.localizedDescription)
                showsFailure = true
            }
        }
    }
}

/// Shown after saving, because only the user can set the system wallpaper.
private struct WallpaperSavedSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let steps = [
        "Open the Photos app and find the image in your library.",
        "Tap the image, then tap Share.",
        "Scroll down and choose Use as Wallpaper."
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Saved to Photos").font(.system(.title2, weight: .semibold)).foregroundStyle(BK.primary)
                        .accessibilityAddTraits(.isHeader)
                    Text("iOS doesn't let apps change your wallpaper. To set it yourself:")
                        .font(.bkBody).foregroundStyle(BK.secondary)
                }
                ForEach(steps.indices, id: \.self) { index in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text("\(index + 1)").font(.bkLabel).foregroundStyle(BK.secondary)
                        Text(steps[index]).font(.bkBody).foregroundStyle(BK.primary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, BK.margin)
            .padding(.top, 32)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Done") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, BK.margin)
                .padding(.vertical, 12)
                .background(BK.surface)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(BK.surface)
    }
}
