import Foundation

/// Fetches Quran data from the free AlQuran Cloud API (https://alquran.cloud).
/// Responses are cached on disk, so anything you have opened once works offline.
enum QuranService {
    private static let base = "https://api.alquran.cloud/v1"
    private static let arabicEdition = "quran-uthmani"
    private static let fallbackEdition = "en.sahih"
    private static var translationEdition: String { AppLanguage.find(Localizer.code).edition }

    private static var cacheDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    static func fetchSurahs() async throws -> [Surah] {
        let url = URL(string: "\(base)/surah")!
        let response = try await load(APIResponse<[Surah]>.self, url: url, cacheName: "surahs.json")
        return response.data
    }

    static func fetchAyahs(surah: Int) async throws -> [AyahRow] {
        do {
            return try await fetchAyahs(surah: surah, edition: translationEdition)
        } catch {
            // If the chosen translation is unavailable, fall back to English instead of failing.
            if translationEdition != fallbackEdition {
                return try await fetchAyahs(surah: surah, edition: fallbackEdition)
            }
            throw error
        }
    }

    private static func fetchAyahs(surah: Int, edition: String) async throws -> [AyahRow] {
        let url = URL(string: "\(base)/surah/\(surah)/editions/\(arabicEdition),\(edition)")!
        let response = try await load(APIResponse<[APISurahContent]>.self, url: url, cacheName: "surah-\(surah)-\(edition).json")
        guard response.data.count == 2 else { throw URLError(.cannotParseResponse) }
        let arabic = response.data[0].ayahs
        let translation = response.data[1].ayahs
        return zip(arabic, translation).map { (a, t) in
            AyahRow(number: a.numberInSurah, arabic: a.text, translation: t.text)
        }
    }

    private static func load<T: Codable>(_ type: T.Type, url: URL, cacheName: String) async throws -> T {
        let file = cacheDir.appendingPathComponent(cacheName)
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode(T.self, from: data)
            try? data.write(to: file)
            return decoded
        } catch {
            if let data = try? Data(contentsOf: file),
               let decoded = try? JSONDecoder().decode(T.self, from: data) {
                return decoded
            }
            throw error
        }
    }
}

// MARK: - Random verse for the Quotes tab

struct Quote: Identifiable, Equatable {
    let id: String
    let arabic: String
    let translation: String
    let surah: Int
    let surahArabic: String
    let surahEnglish: String
    let ayah: Int
}

private struct APIQuoteSurah: Codable {
    let number: Int
    let name: String
    let englishName: String
}

private struct APIQuoteAyah: Codable {
    let text: String
    let numberInSurah: Int
    let surah: APIQuoteSurah
}

extension QuranService {
    /// Picks a random ayah. The Arabic comes straight from the API (never retyped).
    /// Very long ayahs, and ayah 1 of surahs that carry the Bismillah inside the text, are skipped so the quote reads cleanly.
    static func randomQuote() async throws -> Quote {
        let edition = AppLanguage.find(Localizer.code).edition
        var lastError: Error = URLError(.cannotParseResponse)

        for _ in 0..<6 {
            let number = Int.random(in: 1...6236)
            guard let url = URL(string: "https://api.alquran.cloud/v1/ayah/\(number)/editions/quran-uthmani,\(edition)") else { continue }
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let decoded = try JSONDecoder().decode(APIResponse<[APIQuoteAyah]>.self, from: data)
                guard decoded.data.count == 2 else { throw URLError(.cannotParseResponse) }
                let arabic = decoded.data[0]
                let translated = decoded.data[1]

                let carriesBismillah = arabic.numberInSurah == 1 && arabic.surah.number != 1 && arabic.surah.number != 9
                if carriesBismillah || arabic.text.count > 320 { continue }

                return Quote(id: "\(arabic.surah.number):\(arabic.numberInSurah)",
                             arabic: arabic.text,
                             translation: translated.text,
                             surah: arabic.surah.number,
                             surahArabic: arabic.surah.name,
                             surahEnglish: arabic.surah.englishName,
                             ayah: arabic.numberInSurah)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }
}
