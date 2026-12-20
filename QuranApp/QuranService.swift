import Foundation

/// Fetches Quran data from the free AlQuran Cloud API (https://alquran.cloud).
/// Responses are cached on disk, so anything you have opened once works offline.
enum QuranService {
    private static let base = "https://api.alquran.cloud/v1"
    private static let arabicEdition = "quran-uthmani"
    private static let translationEdition = "en.sahih"

    private static var cacheDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    static func fetchSurahs() async throws -> [Surah] {
        let url = URL(string: "\(base)/surah")!
        let response = try await load(APIResponse<[Surah]>.self, url: url, cacheName: "surahs.json")
        return response.data
    }

    static func fetchAyahs(surah: Int) async throws -> [AyahRow] {
        let url = URL(string: "\(base)/surah/\(surah)/editions/\(arabicEdition),\(translationEdition)")!
        let response = try await load(APIResponse<[APISurahContent]>.self, url: url, cacheName: "surah-\(surah).json")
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
