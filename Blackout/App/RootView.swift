import SwiftUI

struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView(selection: $store.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                screen(tab)
                    .tabItem { Label(tab.title, systemImage: tab.symbol) }
                    .tag(tab)
            }
        }
        .accessibilityHidden(!store.data.hasSeenIntro)
        .overlay(alignment: .top) { ToastView(message: store.toast) }
        .overlay {
            if !store.data.hasSeenIntro { IntroView() }
        }
    }

    @ViewBuilder
    private func screen(_ tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .wallpapers: WallpaperGalleryView()
        case .icons: IconStudioView()
        case .widgets: WidgetStudioView()
        case .themes: ThemesView()
        }
    }
}
