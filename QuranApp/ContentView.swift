import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SurahListView()
                .tabItem { Label("Quran", systemImage: "book") }
            BookmarksView()
                .tabItem { Label("Bookmarks", systemImage: "bookmark") }
        }
    }
}
