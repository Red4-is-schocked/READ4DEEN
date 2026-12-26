import SwiftUI
import UserNotifications
import CoreLocation
import AVFoundation

// Athan audio from AlAdhan's server. Change this link to use another athan.
private let adhanAudioURL = URL(string: "https://cdn.aladhan.com/audio/adhans/a1.mp3")!
private let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
private let reminderKey = "adhanReminderOn"
private let adhanKey = "adhanSoundOn"
private let soundName = "adhan29.caf"

private let fullAdhanFile = FileManager.default
    .urls(for: .documentDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("adhan.mp3")
private let soundsFolder = FileManager.default
    .urls(for: .libraryDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Sounds")

private struct TimingsResponse: Decodable {
    struct Payload: Decodable { let timings: [String: String] }
    let data: Payload
}

@MainActor
final class AdhanManager: NSObject, ObservableObject {
    static let shared = AdhanManager()

    @Published var status = ""

    private let location = CLLocationManager()
    private let center = UNUserNotificationCenter.current()
    private var player: AVAudioPlayer?
    private var job: Task<Void, Never>?

    private var reminderOn: Bool { UserDefaults.standard.bool(forKey: reminderKey) }
    private var adhanOn: Bool { UserDefaults.standard.bool(forKey: adhanKey) }

    private override init() {
        super.init()
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyKilometer
        center.delegate = self
    }

    /// Call when the app opens and when a switch changes.
    func refresh() {
        job?.cancel()
        guard reminderOn || adhanOn else {
            center.removeAllPendingNotificationRequests()
            player?.stop()
            status = ""
            return
        }
        job = Task {
            let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard allowed else {
                status = "Notifications are off. Allow them in iPhone Settings > Read4Deen."
                return
            }
            if location.authorizationStatus == .notDetermined {
                location.requestWhenInUseAuthorization()
            } else {
                location.requestLocation()
            }
            await schedule()
        }
    }

    private func schedule() async {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: "adhanLat") != nil else {
            status = "Waiting for your location..."
            return
        }
        let lat = defaults.double(forKey: "adhanLat")
        let lon = defaults.double(forKey: "adhanLon")

        var soundReady = false
        if adhanOn {
            status = "Preparing athan..."
            soundReady = await Self.prepareSound()
        }

        let dayFormat = DateFormatter()
        dayFormat.locale = Locale(identifier: "en_US_POSIX")
        dayFormat.calendar = Calendar(identifier: .gregorian)
        dayFormat.dateFormat = "dd-MM-yyyy"
        let iso = ISO8601DateFormatter()

        var requests: [UNNotificationRequest] = []

        // iPhone keeps at most 64 waiting notifications, so plan about 6 days.
        for offset in 0..<7 {
            guard let day = Calendar.current.date(byAdding: .day, value: offset, to: Date()) else { continue }
            var link = "https://api.aladhan.com/v1/timings/\(dayFormat.string(from: day))"
            link += "?latitude=\(lat)&longitude=\(lon)&iso8601=true"
            // Same calculation method as the prayer screen, if one was chosen.
            if let method = defaults.object(forKey: "prayerMethodManual") as? Int, method > 0 {
                link += "&method=\(method)"
            }
            guard let url = URL(string: link),
                  let (data, _) = try? await URLSession.shared.data(from: url),
                  let result = try? JSONDecoder().decode(TimingsResponse.self, from: data)
            else { break }

            for name in prayerNames {
                guard let text = result.data.timings[name],
                      let time = iso.date(from: text) else { continue }

                if reminderOn {
                    add(&requests, id: "remind-\(offset)-\(name)",
                        title: "\(name) in 5 minutes",
                        body: "Get ready for prayer.",
                        date: time.addingTimeInterval(-300),
                        sound: .default)
                }
                if adhanOn {
                    add(&requests, id: "adhan-\(offset)-\(name)",
                        title: "It's time for \(name)",
                        body: "Tap to hear the full athan.",
                        date: time,
                        sound: soundReady
                            ? UNNotificationSound(named: UNNotificationSoundName(soundName))
                            : .default)
                }
            }
        }

        if Task.isCancelled { return }
        guard !requests.isEmpty else {
            status = "Couldn't load prayer times. Check your internet."
            return
        }

        center.removeAllPendingNotificationRequests()
        for request in requests.prefix(60) {
            if Task.isCancelled { return }
            try? await center.add(request)
        }
        status = adhanOn && !soundReady
            ? "Scheduled, but the athan didn't download. Using the normal sound."
            : "Notifications are scheduled."
    }

    private func add(_ list: inout [UNNotificationRequest], id: String, title: String,
                     body: String, date: Date, sound: UNNotificationSound) {
        guard date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = sound
        let parts = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        list.append(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    /// Downloads the athan and cuts a 29 second copy (iPhone's limit is 30).
    nonisolated private static func prepareSound() async -> Bool {
        let files = FileManager.default
        let target = soundsFolder.appendingPathComponent(soundName)
        if files.fileExists(atPath: target.path), files.fileExists(atPath: fullAdhanFile.path) {
            return true
        }
        do {
            let (data, response) = try await URLSession.shared.data(from: adhanAudioURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return false }
            try data.write(to: fullAdhanFile, options: .atomic)
            try files.createDirectory(at: soundsFolder, withIntermediateDirectories: true)
            try? files.removeItem(at: target)
            try cut(from: fullAdhanFile, to: target, seconds: 29)
            return true
        } catch {
            try? files.removeItem(at: target)
            return false
        }
    }

    nonisolated private static func cut(from source: URL, to target: URL, seconds: Double) throws {
        let input = try AVAudioFile(forReading: source)
        let format = input.processingFormat
        let frames = AVAudioFrameCount(min(Double(input.length), seconds * format.sampleRate))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try input.read(into: buffer, frameCount: frames)
        let output = try AVAudioFile(forWriting: target, settings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: format.sampleRate,
            AVNumberOfChannelsKey: format.channelCount,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ])
        try output.write(from: buffer)
    }

    func playFullAdhan() {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: fullAdhanFile)
        player?.play()
    }

    func stopAdhan() { player?.stop() }

    /// Sends both notifications in a few seconds so you can check them.
    func test() {
        Task {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            let ready = await Self.prepareSound()
            var list: [UNNotificationRequest] = []
            add(&list, id: "remind-test", title: "Prayer in 5 minutes", body: "Test",
                date: Date().addingTimeInterval(5), sound: .default)
            add(&list, id: "adhan-test", title: "Athan test", body: "Tap to hear the full athan.",
                date: Date().addingTimeInterval(15),
                sound: ready ? UNNotificationSound(named: UNNotificationSoundName(soundName)) : .default)
            for request in list { try? await center.add(request) }
            status = "Test sent. Lock your phone now."
        }
    }
}

extension AdhanManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let state = manager.authorizationStatus
        if state == .authorizedWhenInUse || state == .authorizedAlways {
            manager.requestLocation()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let spot = locations.last?.coordinate else { return }
        Task { @MainActor in
            let defaults = UserDefaults.standard
            let moved = defaults.object(forKey: "adhanLat") == nil
                || abs(defaults.double(forKey: "adhanLat") - spot.latitude) > 0.1
                || abs(defaults.double(forKey: "adhanLon") - spot.longitude) > 0.1
            guard moved else { return }
            defaults.set(spot.latitude, forKey: "adhanLat")
            defaults.set(spot.longitude, forKey: "adhanLon")
            refresh()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

extension AdhanManager: UNUserNotificationCenterDelegate {
    // The app is open when the notification arrives.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        let isAdhan = notification.request.identifier.hasPrefix("adhan-")
        if isAdhan && FileManager.default.fileExists(atPath: fullAdhanFile.path) {
            Task { @MainActor in AdhanManager.shared.playFullAdhan() }
            done([.banner, .list])
        } else {
            done([.banner, .list, .sound])
        }
    }

    // The user tapped the notification.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse,
                                            withCompletionHandler done: @escaping () -> Void) {
        if response.notification.request.identifier.hasPrefix("adhan-") {
            Task { @MainActor in AdhanManager.shared.playFullAdhan() }
        }
        done()
    }
}

// MARK: - Settings switches

struct AdhanSettingsSection: View {
    @ObservedObject private var manager = AdhanManager.shared
    @AppStorage(reminderKey) private var reminder = false
    @AppStorage(adhanKey) private var adhan = false

    private let gold = Color(red: 0.83, green: 0.69, blue: 0.22)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Prayer notifications").font(.headline).foregroundColor(gold)
            Toggle("Reminder 5 minutes before", isOn: $reminder)
            Toggle("Athan at prayer time", isOn: $adhan)
            HStack {
                Button("Test") { manager.test() }
                Spacer()
                Button("Stop athan") { manager.stopAdhan() }
            }
            .buttonStyle(.bordered)
            if !manager.status.isEmpty {
                Text(manager.status).font(.footnote).foregroundColor(.secondary)
            }
        }
        .tint(gold)
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(gold.opacity(0.08)))
        .onChange(of: reminder) { _ in manager.refresh() }
        .onChange(of: adhan) { _ in manager.refresh() }
    }
}

// MARK: - Keeps notifications up to date

private struct AdhanRefresher: ViewModifier {
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .onAppear { AdhanManager.shared.refresh() }
            .onChange(of: phase) { newPhase in
                if newPhase == .active { AdhanManager.shared.refresh() }
            }
    }
}

extension View {
    func adhanNotifications() -> some View { modifier(AdhanRefresher()) }
}
