import SwiftUI

@main
struct QuranReaderApp: App {
    @StateObject private var bookmarks = BookmarkStore()
    @StateObject private var audio = AudioPlayer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bookmarks)
                .environmentObject(audio)
        }
    }
}
