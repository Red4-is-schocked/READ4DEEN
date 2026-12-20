import SwiftUI

@main
struct QuranReaderApp: App {
    @StateObject private var bookmarks = BookmarkStore()
    @StateObject private var audio = AudioPlayer()
    @StateObject private var prayer = PrayerStore()

    init() {
        Theme.applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bookmarks)
                .environmentObject(audio)
                .environmentObject(prayer)
        }
    }
}
