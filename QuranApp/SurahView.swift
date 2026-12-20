import SwiftUI

struct SurahView: View {
    let route: SurahRoute

    @EnvironmentObject private var bookmarks: BookmarkStore
    @EnvironmentObject private var audio: AudioPlayer
    @AppStorage("lastReadSurah") private var lastRead = 0
    @AppStorage("arabicFontSize") private var arabicSize = 28.0

    @State private var rows: [AyahRow] = []
    @State private var loading = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if loading {
                ProgressView("Loading…")
            } else if let errorMessage = errorMessage {
                VStack(spacing: 12) {
                    Text(errorMessage).foregroundStyle(.secondary)
                    Button("Try again") { Task { await load() } }
                }
            } else {
                content
            }
        }
        .navigationTitle(route.englishName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Menu {
                    Button("Larger text") { arabicSize = min(arabicSize + 2, 44) }
                    Button("Smaller text") { arabicSize = max(arabicSize - 2, 20) }
                } label: {
                    Image(systemName: "textformat.size")
                }
                Button {
                    audio.toggle(surah: route.number)
                } label: {
                    Image(systemName: isPlayingThis ? "pause.circle.fill" : "play.circle.fill")
                }
            }
        }
        .task {
            lastRead = route.number
            await load()
        }
    }

    private var isPlayingThis: Bool {
        audio.currentSurah == route.number && audio.isPlaying
    }

    private var content: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text(route.arabicName)
                        .font(.system(size: 34))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    ForEach(rows) { row in
                        ayahView(row).id(row.number)
                        Divider()
                    }
                }
                .padding(.horizontal)
            }
            .onAppear {
                if let target = route.focusAyah {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        proxy.scrollTo(target, anchor: .top)
                    }
                }
            }
        }
    }

    private func ayahView(_ row: AyahRow) -> some View {
        let bookmark = Bookmark(surah: route.number, ayah: row.number,
                                englishName: route.englishName, arabicName: route.arabicName)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(row.number)")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.secondary.opacity(0.15)))
                Spacer()
                Button {
                    bookmarks.toggle(bookmark)
                } label: {
                    Image(systemName: bookmarks.contains(bookmark) ? "bookmark.fill" : "bookmark")
                }
                .buttonStyle(.borderless)
            }
            Text(row.arabic)
                .font(.system(size: arabicSize))
                .lineSpacing(12)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Text(row.translation)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 16)
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            rows = try await QuranService.fetchAyahs(surah: route.number)
        } catch {
            errorMessage = "Could not load this surah. Check your connection."
        }
        loading = false
    }
}
