import SwiftUI

struct HomeView: View {
    @Environment(DeviceMonitor.self) private var device
    @State private var openWallpaper: Wallpaper? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: BK.section) {
                    HomeGreeting().appear(0)
                    HomeHero(openWallpaper: $openWallpaper).appear(1)
                    HomeDeviceStrip().appear(2)
                    HomeQuickAccess().appear(3)
                    HomeRecentThemes()
                    HomeFeaturedWallpapers(openWallpaper: $openWallpaper).appear(5)
                }
                .padding(.top, 12)
                .padding(.bottom, 48)
            }
            // Replaces the system bar on this screen only; pushed screens get theirs back.
            .safeAreaInset(edge: .top, spacing: 0) { HomeTopBar() }
            .screenBackground()
            .navigationTitle("Home")
            .toolbar(.hidden, for: .navigationBar)
            // Value-based: applying a theme removes its link from "Recently used", which must not pop its screen.
            .navigationDestination(for: Theme.self) { ThemeDetailView(theme: $0) }
            .onAppear { device.refresh() }
            .fullScreenCover(item: $openWallpaper) { WallpaperDetailView(wallpaper: $0) }
        }
    }
}

private struct HomeTopBar: View {
    var body: some View {
        HStack {
            Wordmark(height: 16)
            Spacer()
            NavigationLink { SettingsView() } label: {
                Image(systemName: "gearshape")
                    .font(.system(.title3))
                    .foregroundStyle(BK.primary)
                    .frame(width: 44, height: 44, alignment: .trailing)
                    .contentShape(.rect)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Settings")
            .accessibilityIdentifier("home.settings")
        }
        .padding(.horizontal, BK.margin)
        .background(BK.background)
    }
}

private struct HomeGreeting: View {
    var body: some View {
        TimelineView(.everyMinute) { context in
            HStack(alignment: .firstTextBaseline) {
                Text(greeting(at: context.date))
                    .font(.system(.title3, weight: .medium))
                    .foregroundStyle(BK.primary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 16)
                Text(context.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .font(.bkLabel)
                    .foregroundStyle(BK.secondary)
            }
        }
        .padding(.horizontal, BK.margin)
    }

    private func greeting(at date: Date) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<18: "Good afternoon"
        default: "Good evening"
        }
    }
}
