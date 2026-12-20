import Foundation

/// Prayer times from the free Aladhan API (https://aladhan.com/prayer-times-api).
enum PrayerService {
    static func fetch(latitude: Double, longitude: Double, method: Int) async throws -> PrayerData {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "dd-MM-yyyy"

        guard var comps = URLComponents(string: "https://api.aladhan.com/v1/timings/\(f.string(from: Date()))") else {
            throw URLError(.badURL)
        }
        comps.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "method", value: String(method))
        ]
        guard let url = comps.url else { throw URLError(.badURL) }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(PrayerResponse.self, from: data).data
    }
}
