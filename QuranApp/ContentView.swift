import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "moon.stars.fill") }
            SurahListView()
                .tabItem { Label("Quran", systemImage: "book.fill") }
            BookmarksView()
                .tabItem { Label("Saved", systemImage: "bookmark.fill") }
        }
        .tint(Theme.gold)
        .preferredColorScheme(.dark)
    }
}
