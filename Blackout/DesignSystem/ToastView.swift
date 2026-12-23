import SwiftUI

/// Short confirmation at the top of the screen. `Store.notify` already announces it to VoiceOver.
struct ToastView: View {
    let message: String?

    var body: some View {
        ZStack {
            if let message {
                Text(message)
                    .font(.bkBody.weight(.medium))
                    .foregroundStyle(BK.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(BK.raised, in: .rect(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(BK.line, lineWidth: 1)
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, BK.margin).padding(.top, 8)
        .motion(value: message)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
