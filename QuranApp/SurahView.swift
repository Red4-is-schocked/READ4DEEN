import SwiftUI

struct SurahView: View {
    let route: SurahRoute

    @EnvironmentObject private var bookmarks: BookmarkStore
    @EnvironmentObject private var audio: AudioPlayer
    @AppStorage("lastReadSurah") private var lastRead = 0
    @AppStorage("lastReadName") private var lastReadName = ""
    @AppStorage("lastReadArabic") private var lastReadArabic = ""
    @AppStorage("arabicFontSize") private var arabicSize = 28.0

    @State private var rows: [AyahRow] = []
    @State private var loading = true
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            LuxuryBackground()
            Group {
                if loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Theme.gold))
                        .scaleEffect(1.3)
                } else if let errorMessage = errorMessage {
                    VStack(spacing: 14) {
                        Text(errorMessage)
                            .multilineTextAlignment(.center)
                            .foregroundColor(Theme.cream.opacity(0.75))
                        GoldButton(title: L("Try again")) { Task { await load() } }
                    }
                    .padding(24)
                    .luxuryCard()
                    .padding()
                } else {
                    content
                }
            }
        }
        .navigationTitle(route.englishName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Menu {
                    Button(L("Larger text")) { arabicSize = min(arabicSize + 2, 44) }
                    Button(L("Smaller text")) { arabicSize = max(arabicSize - 2, 20) }
                } label: {
                    Image(systemName: "textformat.size")
                }
                Button {
                    Haptics.tap()
                    audio.toggle(surah: route.number)
                } label: {
                    Image(systemName: isPlayingThis ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 22))
                        .id(isPlayingThis)
                        .transition(.scale.combined(with: .opacity))
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: isPlayingThis)
            }
        }
        .task {
            lastRead = route.number
            lastReadName = route.englishName
            lastReadArabic = route.arabicName
            await load()
        }
    }

    private var isPlayingThis: Bool {
        audio.currentSurah == route.number && audio.isPlaying
    }

    private var content: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 16) {
                    VStack(spacing: 10) {
                        Text(route.arabicName)
                            .font(.system(size: 46))
                            .foregroundStyle(Theme.goldGradient)
                        Text(route.englishName)
                            .font(.serif(18, .medium))
                            .foregroundColor(Theme.cream.opacity(0.8))
                        GoldRule()
                            .padding(.horizontal, 40)
                    }
                    .padding(.vertical, 20)
                    .fadeUp()

                    ForEach(rows) { row in
                        ayahView(row)
                            .id(row.number)
                            .fadeUp()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .onAppear {
                if let target = route.focusAyah {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        withAnimation(.easeInOut(duration: 0.6)) {
                            proxy.scrollTo(target, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    private func ayahView(_ row: AyahRow) -> some View {
        let bookmark = Bookmark(surah: route.number, ayah: row.number,
                                englishName: route.englishName, arabicName: route.arabicName)
        let saved = bookmarks.contains(bookmark)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                NumberBadge(number: row.number)
                Spacer()
                Button {
                    Haptics.tap()
                    bookmarks.toggle(bookmark)
                } label: {
                    Image(systemName: saved ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.goldGradient)
                        .scaleEffect(saved ? 1.18 : 1)
                        .animation(.spring(response: 0.35, dampingFraction: 0.5), value: saved)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(PressableStyle())
            }

            Text(row.arabic)
                .font(.system(size: arabicSize))
                .lineSpacing(14)
                .foregroundColor(Theme.cream)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .leftToRight)

            GoldRule()

            Text(row.translation)
                .font(.system(size: 16, design: .serif))
                .lineSpacing(4)
                .foregroundColor(Theme.cream.opacity(0.72))
        }
        .padding(18)
        .luxuryCard(radius: 20)
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            rows = try await QuranService.fetchAyahs(surah: route.number)
        } catch {
            errorMessage = L("Could not load this surah. Check your connection.")
        }
        loading = false
    }
}
