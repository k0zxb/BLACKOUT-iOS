import SwiftUI
import UIKit

struct PrivacyView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BK.section) {
                SettingsFacts(title: "Your data", facts: [
                    .init(title: "Nothing is collected", detail: "No accounts, no analytics and no network requests."),
                    .init(title: "Stored on this device", detail: "Your themes, designs and preferences are saved on this device. If you back it up, they're part of that backup.")
                ])
                SettingsFacts(title: "Photos", facts: [
                    .init(title: "Importing", detail: "The iOS photo picker shares only the photos you choose. BLACKOUT keeps its own copy of each one until you delete it."),
                    .init(title: "Saving", detail: "BLACKOUT asks for permission to add to Photos only when you save an image. That permission doesn't let it see your library.")
                ])
                SettingsFacts(title: "Device", facts: [
                    .init(title: "Battery and storage", detail: "Read live to show them to you, and never stored.")
                ])
                Button("Open BLACKOUT in iOS Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, BK.margin)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .screenBackground()
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
