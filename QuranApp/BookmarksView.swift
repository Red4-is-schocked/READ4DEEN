import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var bookmarks: BookmarkStore

    var body: some View {
        NavigationStack {
            Group {
                if bookmarks.items.isEmpty {
                    Text("No bookmarks yet.\nTap the bookmark icon on any ayah.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding()
                } else {
                    List {
                        ForEach(bookmarks.items) { b in
                            NavigationLink(value: SurahRoute(number: b.surah,
                                                             englishName: b.englishName,
                                                             arabicName: b.arabicName,
                                                             focusAyah: b.ayah)) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(b.englishName).font(.headline)
                                        Text("Ayah \(b.ayah)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(b.arabicName).font(.title3)
                                }
                            }
                        }
                        .onDelete { bookmarks.remove(at: $0) }
                    }
                }
            }
            .navigationTitle("Bookmarks")
            .navigationDestination(for: SurahRoute.self) { SurahView(route: $0) }
        }
    }
}
