import Foundation
import CoreLocation

/// Gets the device location, then loads today's prayer times for it.
final class PrayerStore: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum Phase { case idle, locating, loading, loaded, denied, failed }

    static let methods: [CalcMethod] = [
        CalcMethod(id: 3, name: "Muslim World League"),
        CalcMethod(id: 21, name: "Morocco"),
        CalcMethod(id: 5, name: "Egyptian General Authority"),
        CalcMethod(id: 4, name: "Umm Al-Qura, Makkah"),
        CalcMethod(id: 2, name: "ISNA (North America)"),
        CalcMethod(id: 1, name: "Karachi"),
        CalcMethod(id: 13, name: "Turkey (Diyanet)"),
        CalcMethod(id: 12, name: "France (UOIF)"),
        CalcMethod(id: 19, name: "Algeria"),
        CalcMethod(id: 18, name: "Tunisia")
    ]

    // Used until the user picks a method by hand.
    private static let countryMethods: [String: Int] = [
        "MA": 21, "DZ": 19, "TN": 18, "EG": 5, "SA": 4,
        "TR": 13, "FR": 12, "US": 2, "CA": 2, "PK": 1
    ]

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var data: PrayerData?
    @Published private(set) var placeName = ""
    @Published private(set) var method = 3

    private struct Cache: Codable {
        let data: PrayerData
        let place: String
        let day: String
    }

    private let manager = CLLocationManager()
    private let defaults = UserDefaults.standard
    private var lastLocation: CLLocation?
    private var lastFetch: Date?
    private var isLoading = false
    private var pending: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        method = (defaults.object(forKey: "prayerMethod") as? Int) ?? 3
        if let cached = readCache() {
            data = cached.data
            placeName = cached.place
            phase = .loaded
        }
    }

    // MARK: Public

    func start(force: Bool = false) {
        if !force, let last = lastFetch, Date().timeIntervalSince(last) < 600 { return }
        switch manager.authorizationStatus {
        case .notDetermined:
            if data == nil { phase = .locating }
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            if data == nil { phase = .locating }
            manager.requestLocation()
        default:
            if data == nil { phase = .denied }
        }
    }

    func setMethod(_ id: Int) {
        method = id
        defaults.set(id, forKey: "prayerMethod")
        defaults.set(true, forKey: "prayerMethodManual")
        if let location = lastLocation {
            Task { await self.load(for: location) }
        } else {
            start(force: true)
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            if data == nil { phase = .denied }
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        lastLocation = location
        Task { await self.load(for: location) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if data == nil { phase = .failed }
    }

    // MARK: Loading

    @MainActor
    private func load(for location: CLLocation) async {
        if isLoading {
            pending = location
            return
        }
        isLoading = true
        if data == nil { phase = .loading }

        let geo = await geocode(location)
        if !defaults.bool(forKey: "prayerMethodManual"),
           let code = geo.country,
           let auto = PrayerStore.countryMethods[code] {
            method = auto
            defaults.set(auto, forKey: "prayerMethod")
        }

        do {
            let result = try await PrayerService.fetch(latitude: location.coordinate.latitude,
                                                       longitude: location.coordinate.longitude,
                                                       method: method)
            data = result
            if !geo.name.isEmpty { placeName = geo.name }
            phase = .loaded
            lastFetch = Date()
            writeCache()
        } catch {
            if data == nil { phase = .failed }
        }

        isLoading = false
        if let next = pending {
            pending = nil
            await load(for: next)
        }
    }

    private func geocode(_ location: CLLocation) async -> (name: String, country: String?) {
        do {
            let marks = try await CLGeocoder().reverseGeocodeLocation(location)
            if let p = marks.first {
                let name = [p.locality ?? p.administrativeArea, p.country]
                    .compactMap { $0 }
                    .joined(separator: ", ")
                return (name, p.isoCountryCode)
            }
        } catch {}
        return ("", nil)
    }

    // MARK: Cache (so today's times show instantly, even offline)

    private var todayKey: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private func readCache() -> Cache? {
        guard let raw = defaults.data(forKey: "prayerCache.v1"),
              let cache = try? JSONDecoder().decode(Cache.self, from: raw),
              cache.day == todayKey else { return nil }
        return cache
    }

    private func writeCache() {
        guard let current = data else { return }
        let cache = Cache(data: current, place: placeName, day: todayKey)
        if let encoded = try? JSONEncoder().encode(cache) {
            defaults.set(encoded, forKey: "prayerCache.v1")
        }
    }
}
