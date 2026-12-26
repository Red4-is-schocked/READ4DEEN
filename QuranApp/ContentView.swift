import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject private var bar = BarState.shared

    @State private var visited: Set<AppTab> = [.home]
    @State private var quoteTrigger = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            pages
                // Rebuilding the pages makes every label and colour switch at once.
                .id(settings.languageCode + settings.palette.rawValue)

            if !bar.keyboard {
                GlassTabBar()
                    .padding(.bottom, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: bar.tab) { newTab in
            visited.insert(newTab)
            if newTab == .quotes { quoteTrigger += 1 }
        }
        .appEnvironment()
        .sheet(isPresented: $settings.showSettings) {
            SettingsView().appEnvironment()
        }
    }

    /// Pages are created on first visit and then kept, so each tab remembers its place.
    private var pages: some View {
        ZStack {
            ForEach(AppTab.allCases) { item in
                if visited.contains(item) || bar.tab == item {
                    let active = bar.tab == item
                    page(item)
                        .environment(\.tabBarSpace, bar.keyboard ? 0 : 74)
                        .opacity(active ? 1 : 0)
                        .offset(y: active ? 0 : 10)
                        .allowsHitTesting(active)
                        .accessibilityHidden(!active)
                        .zIndex(active ? 1 : 0)
                }
            }
        }
    }

    @ViewBuilder
    private func page(_ item: AppTab) -> some View {
        switch item {
        case .home: HomeView()
        case .quran: SurahListView()
        case .dhikr: DhikrView()
        case .quotes: QuoteView(trigger: quoteTrigger)
        case .friend: FriendView()
        case .hidayah: HidayahView()
        }
    }
}
