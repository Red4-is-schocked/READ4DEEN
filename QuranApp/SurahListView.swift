import SwiftUI

struct SurahListView: View {
    @State private var surahs: [Surah] = []
    @State private var loading = true
    @State private var errorMessage: String?
    @State private var query = ""
    @State private var showSaved = false

    @AppStorage("lastReadSurah") private var lastRead = 0
    @AppStorage("lastReadName") private var lastReadName = ""
    @AppStorage("lastReadArabic") private var lastReadArabic = ""

    private var filtered: [Surah] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return surahs }
        return surahs.filter {
            $0.englishName.lowercased().contains(q)
                || $0.englishNameTranslation.lowercased().contains(q)
                || $0.name.contains(q)
                || String($0.number) == q
        }
    }

    private func route(for surah: Surah) -> SurahRoute {
        SurahRoute(number: surah.number, englishName: surah.englishName, arabicName: surah.name)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                content
            }
            .tabBarSpace()
            .navigationTitle(L("Quran"))
            .navigationDestination(for: SurahRoute.self) { SurahView(route: $0) }
            .searchable(text: $query, prompt: L("Search surah"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Haptics.tap()
                        showSaved = true
                    } label: {
                        Image(systemName: "bookmark.fill")
                    }
                }
            }
            .sheet(isPresented: $showSaved) {
                BookmarksView().appEnvironment().environment(\.tabBarSpace, 0)
            }
        }
        .task { await load() }
    }

    @ViewBuilder
    private var content: some View {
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
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    if query.isEmpty, lastRead > 0, !lastReadName.isEmpty {
                        NavigationLink(value: SurahRoute(number: lastRead, englishName: lastReadName, arabicName: lastReadArabic)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(L("CONTINUE READING"))
                                        .font(.system(size: 11, weight: .semibold))
                                        .kerning(2.5)
                                        .foregroundColor(Theme.gold.opacity(0.8))
                                    Text(lastReadName)
                                        .font(.serif(20))
                                        .foregroundColor(Theme.cream)
                                }
                                Spacer()
                                Text(lastReadArabic)
                                    .font(.system(size: 24))
                                    .foregroundStyle(Theme.goldGradient)
                            }
                            .padding(18)
                            .luxuryCard(radius: 18)
                        }
                        .buttonStyle(PressableStyle())
                        .fadeUp()
                    }

                    ForEach(filtered) { surah in
                        NavigationLink(value: route(for: surah)) {
                            row(surah)
                        }
                        .buttonStyle(PressableStyle())
                        .fadeUp()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }

    private func row(_ surah: Surah) -> some View {
        HStack(spacing: 12) {
            NumberBadge(number: surah.number)
            VStack(alignment: .leading, spacing: 3) {
                Text(surah.englishName)
                    .font(.serif(18, .semibold))
                    .foregroundColor(Theme.cream)
                Text("\(surah.englishNameTranslation) · \(surah.numberOfAyahs) \(L("ayahs"))")
                    .font(.caption)
                    .foregroundColor(Theme.cream.opacity(0.6))
            }
            Spacer()
            Text(surah.name)
                .font(.system(size: 22))
                .foregroundStyle(Theme.goldGradient)
        }
        .padding(14)
        .luxuryCard(radius: 18)
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            surahs = try await QuranService.fetchSurahs()
        } catch {
            errorMessage = L("Could not load the surah list. Check your connection.")
        }
        loading = false
    }
}
