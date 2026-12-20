import SwiftUI

enum AppTab: Hashable {
    case home, quran, dhikr, quotes, friend
}

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings

    @State private var tab: AppTab = .home
    @State private var quoteTrigger = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label(L("Home"), systemImage: "moon.stars.fill") }
                .tag(AppTab.home)
            SurahListView()
                .tabItem { Label(L("Quran"), systemImage: "book.fill") }
                .tag(AppTab.quran)
            DhikrView()
                .tabItem { Label(L("Dhikr"), systemImage: "circle.hexagongrid.fill") }
                .tag(AppTab.dhikr)
            QuoteView(trigger: quoteTrigger)
                .tabItem { Label(L("Quotes"), systemImage: "quote.opening") }
                .tag(AppTab.quotes)
            FriendView()
                .tabItem { Label("Rafiq", systemImage: "bubble.left.and.bubble.right.fill") }
                .tag(AppTab.friend)
        }
        // Rebuilding the tab tree is what makes every label switch language at once.
        .id(settings.languageCode)
        .onChange(of: tab) { newTab in
            if newTab == .quotes { quoteTrigger += 1 }
        }
        .appEnvironment()
        .sheet(isPresented: $settings.showSettings) {
            SettingsView().appEnvironment()
        }
    }
}
