import SwiftUI

/// Lock Screen furniture laid over the wallpaper. Fills the safe area.
struct DetailLockScreen: View {
    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                TimelineView(.everyMinute) { context in
                    VStack(spacing: -4) {
                        Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.system(size: proxy.size.width * 0.056, weight: .semibold))
                        Text(context.date, format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
                            .font(.system(size: proxy.size.width * 0.25, weight: .semibold))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                }
                .padding(.top, proxy.size.height * 0.05)
                Spacer()
                HStack {
                    control("flashlight.off.fill")
                    Spacer()
                    control("camera.fill")
                }
                .padding(.bottom, 16)
            }
            .padding(.horizontal, proxy.size.width * 0.12)
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .foregroundStyle(.white)
    }

    private func control(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20))
            .frame(width: 50, height: 50)
            .background(.ultraThinMaterial, in: .circle)
    }
}

/// Home Screen grid and dock in the given icon set, laid over the wallpaper. Fills the safe area.
struct DetailHomeScreen: View {
    let icons: IconCollection

    private static let dockIDs = ["phone", "safari", "messages", "music"]
    private let dock = Self.dockIDs.compactMap { id in IconApp.all.first { $0.id == id } }
    private let apps = IconApp.all.filter { !Self.dockIDs.contains($0.id) }

    var body: some View {
        GeometryReader { proxy in
            let tile = proxy.size.width * 0.155
            VStack(spacing: 0) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 4),
                          spacing: proxy.size.height * 0.028) {
                    ForEach(apps) { app in
                        VStack(spacing: 5) {
                            icon(app, size: tile)
                            Text(app.name)
                                .font(.system(size: tile * 0.19))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .shadow(color: .black.opacity(0.5), radius: 2) // iOS does this over bright wallpapers
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)
                Spacer(minLength: 0)
                HStack(spacing: 0) {
                    ForEach(dock) { app in
                        icon(app, size: tile).frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 16)
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 32, style: .continuous))
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private func icon(_ app: IconApp, size: CGFloat) -> some View {
        let resolved = icons.resolved(app)
        return IconTile(symbol: resolved.symbol, style: resolved.style, size: size)
    }
}
