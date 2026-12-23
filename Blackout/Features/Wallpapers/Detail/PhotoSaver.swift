import Foundation
import Photos

/// Adds image bytes to the photo library unchanged. Needs add-only permission.
enum PhotoSaver {
    enum Failure: LocalizedError {
        case denied
        case failed(String)

        var errorDescription: String? {
            switch self {
            case .denied: "BLACKOUT can't add to Photos"
            case .failed: "The image wasn't saved"
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .denied: "Allow adding photos for BLACKOUT in Settings, then try again."
            case .failed(let reason): reason
            }
        }
    }

    // nonisolated: Photos runs the change block on its own queue, so it must not inherit the main actor.
    nonisolated static func save(_ data: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw Failure.denied }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
        }
    }
}
