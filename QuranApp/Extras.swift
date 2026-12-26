import SwiftUI
import CoreLocation
import UserNotifications

private func dayKey(_ d: Date = Date(), _ format: String = "yyyy-MM-dd") -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.calendar = Calendar(identifier: .gregorian)
    f.dateFormat = format
    return f.string(from: d)
}
private let five = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

struct ExtrasCard: View {
    @EnvironmentObject private var prayer: PrayerStore
    @State private var open = false
    var body: some View {
        Button { open = true } label: {
            Label("More: Qibla, Ramadan & more", systemImage: "sparkles")
                .foregroundColor(Theme.cream).frame(maxWidth: .infinity).padding(18).luxuryCard()
        }
        .sheet(isPresented: $open) {
            NavigationStack {
                List {
                    NavigationLink("Qibla compass") { QiblaView() }
                    NavigationLink("Khatma planner") { KhatmaView() }
                    NavigationLink("Prayer tracker") { TrackerView() }
                    NavigationLink("Morning & evening adhkar") { AdhkarView() }
                    NavigationLink("Ramadan") { RamadanView() }
                }
                .navigationTitle("More")
                .toolbar { Button("Done") { open = false } }
            }
            .environmentObject(prayer)
            .appEnvironment()
            .environmentObject(AppSettings.shared)
        }
    }
}

final class Compass: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double?
    @Published var qibla: Double?
    private let manager = CLLocationManager()
    func start() {
        manager.delegate = self
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }
    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        guard let c = l.last?.coordinate else { return }
        let lat = c.latitude * .pi / 180, kaaba = 21.4225 * Double.pi / 180
        let d = (39.8262 - c.longitude) * .pi / 180
        let angle = atan2(sin(d), cos(lat) * tan(kaaba) - sin(lat) * cos(d)) * 180 / .pi
        qibla = (angle + 360).truncatingRemainder(dividingBy: 360)
    }
    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        heading = h.trueHeading >= 0 ? h.trueHeading : nil
    }
}

struct QiblaView: View {
    @StateObject private var compass = Compass()
    var body: some View {
        VStack(spacing: 30) {
            if let q = compass.qibla, let h = compass.heading {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 140)).foregroundColor(Theme.gold)
                    .rotationEffect(.degrees(q - h))
                Text("Hold the phone flat. The arrow points to the Qibla (\(Int(q))°).")
            } else {
                Text("Finding direction... Allow location access.")
            }
            Text("Keep away from metal and magnets.").font(.footnote)
        }
        .multilineTextAlignment(.center).padding()
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }
}

struct KhatmaView: View {
    @AppStorage("khatmaDays") private var days = 30
    @AppStorage("khatmaPages") private var read = 0
    var body: some View {
        Form {
            Stepper("Finish in \(days) days", value: $days, in: 5...365)
            Text("Daily goal: \((604 + days - 1) / days) pages")
            Stepper("Pages read: \(read)", value: $read, in: 0...604)
            Button("Add today's goal") { read = min(604, read + (604 + days - 1) / days) }
            ProgressView(value: Double(read), total: 604)
            Button("Start again", role: .destructive) { read = 0 }
        }
        .navigationTitle("Khatma")
    }
}

struct TrackerView: View {
    @AppStorage("prayed") private var saved = ""
    private var done: Set<String> { Set(saved.split(separator: ",").map(String.init)) }
    private var streak: Int {
        var count = 0
        for i in 0..<3650 {
            let day = dayKey(Calendar.current.date(byAdding: .day, value: -i, to: Date())!)
            if five.allSatisfy({ done.contains("\(day) \($0)") }) { count += 1 }
            else if i > 0 { break }
        }
        return count
    }
    var body: some View {
        Form {
            Text("Streak: \(streak) days")
            ForEach(five, id: \.self) { name in
                let key = "\(dayKey()) \(name)"
                Toggle(L(name), isOn: Binding(
                    get: { done.contains(key) },
                    set: { on in
                        var s = done
                        if on { s.insert(key) } else { s.remove(key) }
                        saved = s.joined(separator: ",")
                    }))
            }
        }
        .navigationTitle("Prayer tracker")
    }
}

struct AdhkarView: View {
    @State private var evening = Calendar.current.component(.hour, from: Date()) >= 15
    @State private var counts: [String: Int] = [:]
    @AppStorage("morningAdhkar") private var morningOn = false
    @AppStorage("eveningAdhkar") private var eveningOn = false
    private var list: [(String, Int)] {
        [(evening ? "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ" : "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ", 1),
         ("بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", 3),
         ("رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا", 3),
         ("سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", 100),
         ("أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", 100)]
        + (evening ? [("أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", 3)] : [])
    }
    var body: some View {
        List {
            Picker("Time", selection: $evening) {
                Text("Morning").tag(false)
                Text("Evening").tag(true)
            }.pickerStyle(.segmented)
            ForEach(list, id: \.0) { text, goal in
                Button { counts[text] = min(goal, (counts[text] ?? 0) + 1) } label: {
                    VStack(alignment: .trailing, spacing: 8) {
                        Text(text).font(.title3).multilineTextAlignment(.trailing)
                        Text("\(counts[text] ?? 0) / \(goal)").foregroundColor(Theme.gold)
                    }.frame(maxWidth: .infinity, alignment: .trailing)
                }.foregroundColor(.primary)
            }
            Toggle("Morning reminder (6:00)", isOn: $morningOn)
            Toggle("Evening reminder (17:00)", isOn: $eveningOn)
        }
        .navigationTitle("Adhkar")
        .onChange(of: morningOn) { remind("adhkar-am", hour: 6, on: $0) }
        .onChange(of: eveningOn) { remind("adhkar-pm", hour: 17, on: $0) }
    }
    private func remind(_ id: String, hour: Int, on: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard on else { return }
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            let c = UNMutableNotificationContent()
            c.title = "Time for your adhkar"
            c.sound = .default
            let t = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: 0), repeats: true)
            center.add(UNNotificationRequest(identifier: id, content: c, trigger: t))
        }
    }
}

struct RamadanView: View {
    @EnvironmentObject private var prayer: PrayerStore
    @AppStorage("fasted") private var saved = ""
    private let hijri = Calendar(identifier: .islamicUmmAlQura)
    private var now: DateComponents { hijri.dateComponents([.year, .month, .day], from: Date()) }
    private var daysLeft: Int {
        let start = hijri.nextDate(after: Date(), matching: DateComponents(month: 9, day: 1), matchingPolicy: .nextTime)!
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: start).day ?? 0
    }
    // Time left until Fajr (suhoor ends) or Maghrib (iftar), from today's times.
    private func next(at date: Date) -> String {
        guard let times = UserDefaults.standard.dictionary(forKey: "ramadanTimes") as? [String: Date] else {
            return "Loading times..."
        }
        for (key, title) in [("Fajr", "Suhoor ends in"), ("Maghrib", "Iftar in")] {
            if let t = times[key], t > date {
                let s = Int(t.timeIntervalSince(date))
                return "\(title) \(s / 3600)h \(s / 60 % 60)m \(s % 60)s"
            }
        }
        return "Today's fast is over."
    }
    var body: some View {
        Form {
            if now.month == 9 {
                TimelineView(.periodic(from: Date(), by: 1)) { Text(next(at: $0.date)).font(.title2) }
                Section("Fasting calendar") {
                    ForEach(1...30, id: \.self) { day in
                        let key = "\(now.year ?? 0)-\(day)"
                        let done = Set(saved.split(separator: ",").map(String.init))
                        Toggle("Day \(day)", isOn: Binding(
                            get: { done.contains(key) },
                            set: { on in
                                var s = done
                                if on { s.insert(key) } else { s.remove(key) }
                                saved = s.joined(separator: ",")
                            }))
                    }
                }
            } else {
                Text("About \(daysLeft) days until Ramadan").font(.title2)
                Text("The countdown to suhoor and iftar and the fasting calendar appear in Ramadan. The start depends on the moon sighting.")
            }
        }
        .navigationTitle("Ramadan")
        .task { await load() }
    }
    private func load() async {
        UserDefaults.standard.removeObject(forKey: "ramadanTimes")
        let d = UserDefaults.standard
        let spot = CLLocationManager().location?.coordinate
        let lat = spot?.latitude ?? d.double(forKey: "adhanLat")
        let lon = spot?.longitude ?? d.double(forKey: "adhanLon")
        guard lat != 0 || lon != 0,
              let data = try? await PrayerService.fetch(latitude: lat, longitude: lon, method: prayer.method).timings
        else { return }
        var out: [String: Date] = [:]
        for key in ["Fajr", "Maghrib"] {
            guard let text = data[key] else { continue }
            let p = text.prefix(5).split(separator: ":").compactMap { Int($0) }
            if p.count == 2 { out[key] = Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: Date()) }
        }
        d.set(out, forKey: "ramadanTimes")
    }
}

private struct Tafsir: ViewModifier {
    let surah: Int, ayah: Int
    @State private var open = false
    @State private var text = "Loading..."
    func body(content: Content) -> some View {
        content
            .contextMenu { Button("Tafsir") { open = true } }
            .sheet(isPresented: $open) {
                ScrollView { Text(text).font(.body).padding(24) }
                    .task { await load() }
            }
    }
    // Arabic app language: Al-Muyassar. Otherwise: Ibn Kathir (abridged, English).
    private func load() async {
        let arabic = Localizer.code == "ar"
        let link = arabic ? "https://api.alquran.cloud/v1/ayah/\(surah):\(ayah)/ar.muyassar"
                          : "https://api.quran.com/api/v4/tafsirs/169/by_ayah/\(surah):\(ayah)"
        guard let url = URL(string: link),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let body = json[arabic ? "data" : "tafsir"] as? [String: Any],
              let raw = body["text"] as? String else {
            text = "Couldn't load the tafsir. Check your internet."
            return
        }
        let clean = raw.replacingOccurrences(of: "</(p|h\\d)>", with: "\n\n", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        text = clean.isEmpty ? "No separate note for this ayah. Try the ayah before it." : clean
    }
}

extension View {
    func tafsir(surah: Int, ayah: Int) -> some View { modifier(Tafsir(surah: surah, ayah: ayah)) }
}
