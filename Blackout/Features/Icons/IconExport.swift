import CoreTransferable
import Photos
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 1024 x 1024 artwork. Square and opaque because iOS rounds the corners itself.
private struct IconArtwork: View {
    private static let side: CGFloat = 1024
    let icon: IconOverride

    var body: some View {
        ZStack {
            Color(hex: icon.style.backgroundHex)
            if let borderHex = icon.style.borderHex {
                // Follows the rounded shape iOS cuts out, in the same proportions as `IconTile`.
                RoundedRectangle(cornerRadius: Self.side * 0.225, style: .continuous)
                    .strokeBorder(Color(hex: borderHex), lineWidth: Self.side / 60)
            }
            Image(systemName: icon.symbol)
                .font(.system(size: Self.side * icon.style.scale, weight: icon.style.weight.fontWeight))
                .foregroundStyle(Color(hex: icon.style.foregroundHex))
        }
        .frame(width: Self.side, height: Self.side)
        .clipped()
    }
}

/// Renders only when the user actually shares it.
struct IconPNG: Transferable {
    let name: String
    let icon: IconOverride

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .png) { (item: IconPNG) in
            let data = try await IconPNG.render(item.icon)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(item.name).png")
            try data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }

    @MainActor
    static func render(_ icon: IconOverride) throws -> Data {
        let renderer = ImageRenderer(content: IconArtwork(icon: icon))
        renderer.scale = 1
        renderer.isOpaque = true
        guard let data = renderer.uiImage?.pngData() else { throw IconRenderError() }
        return data
    }
}

private struct IconRenderError: LocalizedError {
    var errorDescription: String? { "The icon image couldn't be created" }
}

/// Saves one icon or a whole set to Photos and shows progress and errors.
struct IconSaveButton: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    let title: String
    let icons: [IconOverride]
    /// Icons saved so far; nil when idle.
    @State private var savedCount: Int? = nil
    @State private var isDone = false
    @State private var failure: String? = nil

    var body: some View {
        VStack(spacing: 10) {
            Button {
                Task { await save() }
            } label: {
                if let savedCount {
                    Text(icons.count > 1 ? "Saving \(savedCount) of \(icons.count)" : "Saving").monospacedDigit()
                } else {
                    Text(title)
                }
            }
            .buttonStyle(SecondaryButtonStyle())

            if let savedCount, icons.count > 1 {
                ProgressView(value: Double(savedCount), total: Double(icons.count))
                    .accessibilityHidden(true)
            }
            if isDone {
                Text("Saved to Photos").font(.bkBody).foregroundStyle(BK.secondary)
            }
        }
        .onChange(of: icons) { isDone = false }
        .alert("Not saved", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            if PHPhotoLibrary.authorizationStatus(for: .addOnly) == .denied,
               let settings = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { openURL(settings) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(failure ?? "")
        }
    }

    @MainActor
    private func save() async {
        guard savedCount == nil else { return }
        store.haptic()
        isDone = false
        var count = 0
        savedCount = 0
        defer { savedCount = nil }
        do {
            for icon in icons {
                try await PhotoSaver.save(IconPNG.render(icon))
                count += 1
                savedCount = count
            }
            isDone = true
            store.notify(count == 1 ? "Icon saved to Photos" : "\(count) icons saved to Photos")
        } catch {
            let reason = [error.localizedDescription, (error as? LocalizedError)?.recoverySuggestion]
                .compactMap { $0 }.joined(separator: ". ")
            failure = count == 0 ? reason : "\(count) of \(icons.count) icons were saved before this. \(reason)"
        }
    }
}
