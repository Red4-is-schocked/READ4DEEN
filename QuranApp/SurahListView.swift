import SwiftUI

struct SurahListView: View {
    @State private var surahs: [Surah] = []
    @State private var loading = true
    @State private var errorMessage: String?
    @State private var query = ""
    @AppStorage("lastReadSurah") private var lastRead = 0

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
            Group {
                if loading {
                    ProgressView("Loading…")
                } else if let errorMessage = errorMessage {
                    VStack(spacing: 12) {
                        Text(errorMessage).foregroundStyle(.secondary)
                        Button("Try again") { Task { await load() } }
                    }
                } else {
                    list
                }
            }
            .navigationTitle("Read4Deen")
            .navigationDestination(for: SurahRoute.self) { SurahView(route: $0) }
            .searchable(text: $query, prompt: "Search surah")
        }
        .task { await load() }
    }

    private var list: some View {
        List {
            if query.isEmpty, lastRead > 0, let last = surahs.first(where: { $0.number == lastRead }) {
                Section("Continue reading") {
                    NavigationLink(value: route(for: last)) {
                        row(last)
                    }
                }
            }
            Section {
                ForEach(filtered) { surah in
                    NavigationLink(value: route(for: surah)) {
                        row(surah)
                    }
                }
            }
        }
    }

    private func row(_ surah: Surah) -> some View {
        HStack {
            Text("\(surah.number)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(surah.englishName).font(.headline)
                Text("\(surah.englishNameTranslation) · \(surah.numberOfAyahs) ayahs")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(surah.name).font(.title3)
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            surahs = try await QuranService.fetchSurahs()
        } catch {
            errorMessage = "Could not load the surah list. Check your connection."
        }
        loading = false
    }
}
