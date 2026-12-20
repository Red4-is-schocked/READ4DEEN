import Foundation

final class BookmarkStore: ObservableObject {
    @Published private(set) var items: [Bookmark] = []
    private let key = "bookmarks.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) {
            items = decoded
        }
    }

    func contains(_ bookmark: Bookmark) -> Bool {
        items.contains { $0.id == bookmark.id }
    }

    func toggle(_ bookmark: Bookmark) {
        if let index = items.firstIndex(where: { $0.id == bookmark.id }) {
            items.remove(at: index)
        } else {
            items.insert(bookmark, at: 0)
        }
        save()
    }

    func remove(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
