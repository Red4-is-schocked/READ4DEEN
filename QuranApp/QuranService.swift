import Foundation

/// Fetches Quran data from the free AlQuran Cloud API (https://alquran.cloud).
/// Responses are cached on disk, so anything you have opened once works offline.
enum QuranService {
    private static let base = "https://api.alquran.cloud/v1"
    private static let arabicEdition = "quran-uthmani"

    private static var cacheDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    static func fetchSurahs() async throws -> [Surah] {
        let url = URL(string: "\(base)/surah")!
        let response = try await load(APIResponse<[Surah]>.self, url: url, cacheName: "surahs.json")
        return response.data
    }

    static func fetchAyahs(surah: Int) async throws -> [AyahRow] {
        let url = URL(string: "\(base)/surah/\(surah)/\(arabicEdition)")!
        let response = try await load(APIResponse<APISurahContent>.self, url: url, cacheName: "surah-\(surah)-\(arabicEdition).json")
        return response.data.ayahs.map { AyahRow(number: $0.numberInSurah, arabic: $0.text) }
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
        var lastError: Error = URLError(.cannotParseResponse)

        for _ in 0..<6 {
            let number = Int.random(in: 1...6236)
            guard let url = URL(string: "https://api.alquran.cloud/v1/ayah/\(number)/quran-uthmani") else { continue }
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let decoded = try JSONDecoder().decode(APIResponse<APIQuoteAyah>.self, from: data)
                let arabic = decoded.data

                let carriesBismillah = arabic.numberInSurah == 1 && arabic.surah.number != 1 && arabic.surah.number != 9
                if carriesBismillah || arabic.text.count > 320 { continue }

                return Quote(id: "\(arabic.surah.number):\(arabic.numberInSurah)",
                             arabic: arabic.text,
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

// MARK: - A chosen verse and its translation

extension QuranService {
    static func quote(reference: String) async throws -> Quote {
        let verse: APIQuoteAyah = try await ayah(reference, edition: "quran-uthmani")
        return Quote(id: reference, arabic: verse.text, surah: verse.surah.number,
                     surahArabic: verse.surah.name, surahEnglish: verse.surah.englishName,
                     ayah: verse.numberInSurah)
    }

    static func translation(reference: String, edition: String) async throws -> String {
        try await ayah(reference, edition: edition).text
    }

    private static func ayah(_ reference: String, edition: String) async throws -> APIQuoteAyah {
        guard let url = URL(string: "https://api.alquran.cloud/v1/ayah/\(reference)/\(edition)") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(APIResponse<APIQuoteAyah>.self, from: data).data
    }
}
