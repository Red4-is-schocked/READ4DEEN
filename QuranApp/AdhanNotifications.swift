import SwiftUI
import UserNotifications
import CoreLocation
import AVFoundation

// Athan audio from AlAdhan's server. Change this link to use another athan.
private var voice: String { UserDefaults.standard.string(forKey: "adhanVoice") ?? "a1" }
private var adhanAudioURL: URL { URL(string: "https://cdn.aladhan.com/audio/adhans/\(voice).mp3")! }
private let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
private let reminderKey = "adhanReminderOn"
private let adhanKey = "adhanSoundOn"
private var soundName: String { "adhan-\(voice).caf" }

private var fullAdhanFile: URL { FileManager.default
    .urls(for: .documentDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("adhan-\(voice).mp3") }
private let soundsFolder = FileManager.default
    .urls(for: .libraryDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Sounds")

// MARK: - Translations (prayer names come from Localization.swift)

private let adhanText: [String: [String: String]] = [
    "ar": [
        "Prayer notifications": "تنبيهات الصلاة",
        "Reminder 5 minutes before": "تذكير قبل 5 دقائق",
        "Athan at prayer time": "الأذان عند وقت الصلاة",
        "Test": "تجربة",
        "Stop athan": "إيقاف الأذان",
        "in 5 minutes": "بعد 5 دقائق",
        "Get ready for prayer.": "استعد للصلاة.",
        "Time to pray:": "حان وقت صلاة",
        "Tap to hear the full athan.": "اضغط لسماع الأذان كاملاً.",
        "Prayer in 5 minutes": "الصلاة بعد 5 دقائق",
        "Athan test": "تجربة الأذان",
        "Notifications are off. Allow them in iPhone Settings > Read4Deen.": "التنبيهات متوقفة. فعّلها من إعدادات الآيفون > Read4Deen.",
        "Waiting for your location...": "في انتظار موقعك...",
        "Preparing athan...": "جارٍ تجهيز الأذان...",
        "Couldn't load prayer times. Check your internet.": "تعذّر تحميل أوقات الصلاة. تحقق من الإنترنت.",
        "Test sent. Lock your phone now.": "أُرسلت التجربة. اقفل هاتفك الآن.",
        "Scheduled, but the athan didn't download. Using the normal sound.": "تمت الجدولة، لكن لم يُحمّل الأذان. سيُستخدم الصوت العادي.",
        "Notifications are scheduled.": "تمت جدولة التنبيهات.",
    ],
    "fr": [
        "Prayer notifications": "Notifications de prière",
        "Reminder 5 minutes before": "Rappel 5 minutes avant",
        "Athan at prayer time": "Adhan à l'heure de la prière",
        "Test": "Tester",
        "Stop athan": "Arrêter l'adhan",
        "in 5 minutes": "dans 5 minutes",
        "Get ready for prayer.": "Préparez-vous pour la prière.",
        "Time to pray:": "C'est l'heure de la prière :",
        "Tap to hear the full athan.": "Touchez pour écouter l'adhan complet.",
        "Prayer in 5 minutes": "Prière dans 5 minutes",
        "Athan test": "Test de l'adhan",
        "Notifications are off. Allow them in iPhone Settings > Read4Deen.": "Notifications désactivées. Activez-les dans Réglages > Read4Deen.",
        "Waiting for your location...": "En attente de votre position...",
        "Preparing athan...": "Préparation de l'adhan...",
        "Couldn't load prayer times. Check your internet.": "Impossible de charger les horaires. Vérifiez internet.",
        "Test sent. Lock your phone now.": "Test envoyé. Verrouillez votre téléphone.",
        "Scheduled, but the athan didn't download. Using the normal sound.": "Programmé, mais l'adhan n'a pas été téléchargé. Son normal utilisé.",
        "Notifications are scheduled.": "Notifications programmées.",
    ],
    "tr": [
        "Prayer notifications": "Namaz bildirimleri",
        "Reminder 5 minutes before": "5 dakika önce hatırlat",
        "Athan at prayer time": "Namaz vaktinde ezan",
        "Test": "Dene",
        "Stop athan": "Ezanı durdur",
        "in 5 minutes": "5 dakika sonra",
        "Get ready for prayer.": "Namaza hazırlanın.",
        "Time to pray:": "Namaz vakti:",
        "Tap to hear the full athan.": "Ezanın tamamı için dokunun.",
        "Prayer in 5 minutes": "Namaza 5 dakika kaldı",
        "Athan test": "Ezan denemesi",
        "Notifications are off. Allow them in iPhone Settings > Read4Deen.": "Bildirimler kapalı. iPhone Ayarlar > Read4Deen'den açın.",
        "Waiting for your location...": "Konumunuz bekleniyor...",
        "Preparing athan...": "Ezan hazırlanıyor...",
        "Couldn't load prayer times. Check your internet.": "Vakitler yüklenemedi. İnterneti kontrol edin.",
        "Test sent. Lock your phone now.": "Deneme gönderildi. Telefonu kilitleyin.",
        "Scheduled, but the athan didn't download. Using the normal sound.": "Planlandı ama ezan indirilemedi. Normal ses kullanılacak.",
        "Notifications are scheduled.": "Bildirimler planlandı.",
    ],
    "ur": [
        "Prayer notifications": "نماز کی اطلاعات",
        "Reminder 5 minutes before": "5 منٹ پہلے یاد دہانی",
        "Athan at prayer time": "نماز کے وقت اذان",
        "Test": "آزمائیں",
        "Stop athan": "اذان روکیں",
        "in 5 minutes": "5 منٹ بعد",
        "Get ready for prayer.": "نماز کی تیاری کریں۔",
        "Time to pray:": "نماز کا وقت:",
        "Tap to hear the full athan.": "پوری اذان سننے کے لیے دبائیں۔",
        "Prayer in 5 minutes": "5 منٹ بعد نماز",
        "Athan test": "اذان کی آزمائش",
        "Notifications are off. Allow them in iPhone Settings > Read4Deen.": "اطلاعات بند ہیں۔ iPhone Settings > Read4Deen میں آن کریں۔",
        "Waiting for your location...": "آپ کے مقام کا انتظار...",
        "Preparing athan...": "اذان تیار ہو رہی ہے...",
        "Couldn't load prayer times. Check your internet.": "اوقات لوڈ نہیں ہوئے۔ انٹرنیٹ چیک کریں۔",
        "Test sent. Lock your phone now.": "آزمائش بھیج دی گئی۔ فون لاک کریں۔",
        "Scheduled, but the athan didn't download. Using the normal sound.": "طے ہو گیا، مگر اذان ڈاؤن لوڈ نہیں ہوئی۔ عام آواز استعمال ہوگی۔",
        "Notifications are scheduled.": "اطلاعات طے ہو گئیں۔",
    ],
    "id": [
        "Prayer notifications": "Notifikasi salat",
        "Reminder 5 minutes before": "Pengingat 5 menit sebelumnya",
        "Athan at prayer time": "Azan saat waktu salat",
        "Test": "Coba",
        "Stop athan": "Hentikan azan",
        "in 5 minutes": "5 menit lagi",
        "Get ready for prayer.": "Bersiaplah untuk salat.",
        "Time to pray:": "Waktunya salat:",
        "Tap to hear the full athan.": "Ketuk untuk mendengar azan lengkap.",
        "Prayer in 5 minutes": "Salat 5 menit lagi",
        "Athan test": "Uji azan",
        "Notifications are off. Allow them in iPhone Settings > Read4Deen.": "Notifikasi mati. Aktifkan di Pengaturan iPhone > Read4Deen.",
        "Waiting for your location...": "Menunggu lokasi Anda...",
        "Preparing athan...": "Menyiapkan azan...",
        "Couldn't load prayer times. Check your internet.": "Gagal memuat jadwal salat. Periksa internet.",
        "Test sent. Lock your phone now.": "Uji terkirim. Kunci ponsel Anda.",
        "Scheduled, but the athan didn't download. Using the normal sound.": "Terjadwal, tetapi azan gagal diunduh. Memakai suara biasa.",
        "Notifications are scheduled.": "Notifikasi sudah dijadwalkan.",
    ],
]

private func tr(_ key: String) -> String {
    adhanText[Localizer.code]?[key] ?? L(key)
}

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
            job = Task { await removeScheduled() }
            player?.stop()
            status = ""
            return
        }
        job = Task {
            let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard allowed else {
                status = tr("Notifications are off. Allow them in iPhone Settings > Read4Deen.")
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

    private func removeScheduled() async {
        let ids = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { ($0.hasPrefix("remind-") || $0.hasPrefix("adhan-")) && !$0.hasSuffix("-test") }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func schedule() async {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: "adhanLat") != nil else {
            status = tr("Waiting for your location...")
            return
        }
        let lat = defaults.double(forKey: "adhanLat")
        let lon = defaults.double(forKey: "adhanLon")

        var soundReady = false
        if adhanOn {
            status = tr("Preparing athan...")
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
            if let method = defaults.object(forKey: "prayerMethod") as? Int {
                link += "&method=\(method)"
            }
            guard let url = URL(string: link),
                  let (data, _) = try? await URLSession.shared.data(from: url),
                  let result = try? JSONDecoder().decode(TimingsResponse.self, from: data)
            else { break }

            for name in prayerNames where !defaults.bool(forKey: "adhanOff-\(name)") {
                guard let text = result.data.timings[name],
                      let time = iso.date(from: text) else { continue }

                if reminderOn {
                    add(&requests, id: "remind-\(offset)-\(name)",
                        title: "\(tr(name)) \(tr("in 5 minutes"))",
                        body: tr("Get ready for prayer."),
                        date: time.addingTimeInterval(-300),
                        sound: .default)
                }
                if adhanOn {
                    add(&requests, id: "adhan-\(offset)-\(name)",
                        title: "\(tr("Time to pray:")) \(tr(name))",
                        body: tr("Tap to hear the full athan."),
                        date: time,
                        sound: soundReady
                            ? UNNotificationSound(named: UNNotificationSoundName(soundName))
                            : .default)
                }
            }
        }

        if Task.isCancelled { return }
        if prayerNames.allSatisfy({ defaults.bool(forKey: "adhanOff-\($0)") }) { await removeScheduled() }
        guard !requests.isEmpty else {
            status = tr("Couldn't load prayer times. Check your internet.")
            return
        }

        await removeScheduled()
        for request in requests.prefix(60) {
            if Task.isCancelled { return }
            try? await center.add(request)
        }
        status = adhanOn && !soundReady
            ? tr("Scheduled, but the athan didn't download. Using the normal sound.")
            : tr("Notifications are scheduled.")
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
            add(&list, id: "remind-test", title: tr("Prayer in 5 minutes"), body: tr("Test"),
                date: Date().addingTimeInterval(5), sound: .default)
            add(&list, id: "adhan-test", title: tr("Athan test"), body: tr("Tap to hear the full athan."),
                date: Date().addingTimeInterval(15),
                sound: ready ? UNNotificationSound(named: UNNotificationSoundName(soundName)) : .default)
            for request in list { try? await center.add(request) }
            status = tr("Test sent. Lock your phone now.")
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
    @AppStorage("adhanVoice") private var voiceID = "a1"

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "bell.badge.fill")
                    .foregroundStyle(Theme.goldGradient)
                Text(tr("Prayer notifications").uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(2)
                    .foregroundColor(Theme.gold.opacity(0.9))
                Spacer()
            }
            Toggle(tr("Reminder 5 minutes before"), isOn: $reminder)
            Toggle(tr("Athan at prayer time"), isOn: $adhan)
            Picker("Athan voice", selection: $voiceID) {
                Text("Ahmad al-Nafees").tag("a1")
                Text("Mishary Alafasy").tag("a9")
                Text("Alafasy (second)").tag("a7")
                Text("Mustafa Özcan").tag("a2")
            }
            ForEach(prayerNames, id: \.self) { PrayerSwitch(name: $0) }
            HStack {
                Button(tr("Test")) { manager.test() }
                Spacer()
                Button(tr("Stop athan")) { manager.stopAdhan() }
            }
            .buttonStyle(.bordered)
            if !manager.status.isEmpty {
                Text(manager.status)
                    .font(.footnote)
                    .foregroundColor(Theme.cream.opacity(0.7))
            }
        }
        .foregroundColor(Theme.cream)
        .tint(Theme.gold)
        .padding(18)
        .luxuryCard()
        .onChange(of: reminder) { _ in manager.refresh() }
        .onChange(of: adhan) { _ in manager.refresh() }
        .onChange(of: voiceID) { _ in manager.stopAdhan(); manager.refresh() }
    }
}

private struct PrayerSwitch: View {
    let name: String
    @AppStorage private var off: Bool
    init(name: String) {
        self.name = name
        _off = AppStorage(wrappedValue: false, "adhanOff-\(name)")
    }
    var body: some View {
        Toggle(L(name), isOn: Binding(get: { !off }, set: { off = !$0 }))
            .onChange(of: off) { _ in AdhanManager.shared.refresh() }
    }
}

// MARK: - Keeps notifications up to date

private struct AdhanRefresher: ViewModifier {
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var settings = AppSettings.shared
    @AppStorage("prayerMethod") private var method = 3

    func body(content: Content) -> some View {
        content
            .onAppear { AdhanManager.shared.refresh() }
            .onChange(of: phase) { newPhase in
                if newPhase == .active { AdhanManager.shared.refresh() }
            }
            .onChange(of: settings.languageCode) { _ in AdhanManager.shared.refresh() }
            .onChange(of: method) { _ in AdhanManager.shared.refresh() }
    }
}

extension View {
    func adhanNotifications() -> some View { modifier(AdhanRefresher()) }
}
