import SwiftUI

@main
struct QuranReaderApp: App {
    @StateObject private var settings = AppSettings.shared
    @StateObject private var bookmarks = BookmarkStore()
    @StateObject private var audio = AudioPlayer()
    @StateObject private var prayer = PrayerStore()
    @StateObject private var dhikr = DhikrStore()
    @StateObject private var friend = FriendChat()

    init() {
        Theme.applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .adhanNotifications()
                .environmentObject(settings)
                .environmentObject(bookmarks)
                .environmentObject(audio)
                .environmentObject(prayer)
                .environmentObject(dhikr)
                .environmentObject(friend)
        }
    }
}
