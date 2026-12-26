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

// MARK: - Hidayah tab

struct HidayahView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        VStack(spacing: 6) {
                            Text("هِدَايَة")
                                .font(.system(size: 46, weight: .bold))
                                .foregroundStyle(Theme.goldGradient)
                            Text(L("Tools for your day"))
                                .font(.serif(16, .medium))
                                .foregroundColor(Theme.cream.opacity(0.75))
                            GoldRule().padding(.horizontal, 60)
                        }
                        .padding(.vertical, 8)
                        .fadeUp()

                        NavigationLink { QiblaView() } label: {
                            tile("Qibla compass", "Find the direction of prayer", "location.north.line.fill")
                        }
                        .buttonStyle(PressableStyle())
                        NavigationLink { KhatmaView() } label: {
                            tile("Khatma planner", "Plan finishing the Quran", "book.closed.fill")
                        }
                        .buttonStyle(PressableStyle())
                        NavigationLink { TrackerView() } label: {
                            tile("Prayer tracker", "Keep your daily streak", "checkmark.seal.fill")
                        }
                        .buttonStyle(PressableStyle())
                        NavigationLink { AdhkarView() } label: {
                            tile("Morning & evening adhkar", "Remembrance with a counter", "sun.and.horizon.fill")
                        }
                        .buttonStyle(PressableStyle())
                        NavigationLink { RamadanView() } label: {
                            tile("Ramadan", "Suhoor, iftar and fasting days", "moon.stars.fill")
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .padding(16)
                }
            }
            .tabBarSpace()
            .navigationTitle(L("Hidayah"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func tile(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(Theme.onGold)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Theme.goldGradient))
            VStack(alignment: .leading, spacing: 3) {
                Text(L(title))
                    .font(.serif(18, .semibold))
                    .foregroundColor(Theme.cream)
                Text(L(subtitle))
                    .font(.caption)
                    .foregroundColor(Theme.cream.opacity(0.65))
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundColor(Theme.gold)
        }
        .padding(16)
        .luxuryCard(radius: 24)
        .fadeUp()
    }
}

private struct ToolScreen<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            LuxuryBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) { content() }
                    .padding(16)
            }
        }
        .tabBarSpace()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Qibla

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
    @ObservedObject private var bar = BarState.shared
    @State private var dial = 0.0

    private var aligned: Bool {
        guard let q = compass.qibla, let h = compass.heading else { return false }
        return abs(shortest(q - h)) < 5
    }

    private func shortest(_ angle: Double) -> Double {
        var d = angle.truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }

    var body: some View {
        ToolScreen(title: L("Qibla compass")) {
            VStack(spacing: 20) {
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Theme.goldGradient)

                ZStack {
                    Circle()
                        .stroke(Theme.gold.opacity(aligned ? 1 : 0.3), lineWidth: aligned ? 7 : 2)
                        .shadow(color: Theme.gold.opacity(aligned ? 0.8 : 0), radius: 14)

                    ZStack {
                        ForEach(0..<72, id: \.self) { i in
                            Capsule()
                                .fill(Theme.cream.opacity(i % 18 == 0 ? 0.9 : 0.3))
                                .frame(width: i % 18 == 0 ? 3 : 1.5, height: i % 18 == 0 ? 15 : 8)
                                .offset(y: -122)
                                .rotationEffect(.degrees(Double(i) * 5))
                        }
                        Text("N")
                            .font(.serif(18, .bold))
                            .foregroundColor(Theme.gold)
                            .offset(y: -98)
                        if let q = compass.qibla {
                            Text("🕋")
                                .font(.system(size: 38))
                                .offset(y: -68)
                                .rotationEffect(.degrees(q))
                        }
                    }
                    .rotationEffect(.degrees(dial))

                    Text(compass.qibla.map { "\(Int($0))°" } ?? "…")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.goldGradient)
                }
                .frame(width: 270, height: 270)
                .padding(14)
                .liquidGlass(in: Circle(), tint: Theme.cardTop.opacity(0.45))

                Text(compass.qibla == nil || compass.heading == nil
                     ? "Finding direction… Allow location access."
                     : (aligned ? "You are facing the Qibla." : "Hold the phone flat and turn until the Kaaba is at the top."))
                    .font(.serif(17, .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Theme.cream)
                Text("Keep away from metal and magnets.")
                    .font(.footnote)
                    .foregroundColor(Theme.cream.opacity(0.6))
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .luxuryCard(radius: 30)
        }
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
        .onReceive(bar.$tab) { tab in
            if tab == .hidayah { compass.start() } else { compass.stop() }
        }
        .onChange(of: compass.heading) { heading in
            guard let heading = heading else { return }
            let current = -dial
            withAnimation(.easeOut(duration: 0.2)) {
                dial = -(current + shortest(heading - current))
            }
        }
        .onChange(of: aligned) { if $0 { Haptics.success() } }
    }
}

// MARK: - Khatma

struct KhatmaView: View {
    @AppStorage("khatmaDays") private var days = 30
    @AppStorage("khatmaPages") private var read = 0

    private var goal: Int { (604 + days - 1) / days }

    var body: some View {
        ToolScreen(title: L("Khatma planner")) {
            ZStack {
                Circle().stroke(Theme.gold.opacity(0.16), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: Double(read) / 604)
                    .stroke(Theme.goldGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.85), value: read)
                VStack(spacing: 4) {
                    Text("\(read * 100 / 604)%")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.goldGradient)
                    Text("\(read) / 604 pages")
                        .font(.footnote)
                        .foregroundColor(Theme.cream.opacity(0.7))
                }
            }
            .frame(width: 210, height: 210)
            .padding(24)
            .frame(maxWidth: .infinity)
            .luxuryCard(radius: 30)

            VStack(spacing: 12) {
                Stepper("Finish in \(days) days", value: $days, in: 5...365)
                Stepper("Pages read: \(read)", value: $read, in: 0...604)
                GoldRule()
                Text("Daily goal: \(goal) pages")
                    .font(.serif(20, .bold))
                    .foregroundColor(Theme.cream)
            }
            .foregroundColor(Theme.cream)
            .padding(18)
            .luxuryCard()

            GoldButton(title: "Add today's goal") {
                Haptics.press()
                read = min(604, read + goal)
            }
            Button("Start again", role: .destructive) { read = 0 }
                .font(.footnote.weight(.semibold))
        }
    }
}

// MARK: - Prayer tracker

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
        let today = dayKey()
        let count = five.filter { done.contains("\(today) \($0)") }.count

        ToolScreen(title: L("Prayer tracker")) {
            VStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Theme.goldGradient)
                Text("\(streak)")
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.cream)
                Text("day streak · \(count) of 5 today")
                    .font(.subheadline)
                    .foregroundColor(Theme.cream.opacity(0.7))
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .luxuryCard(radius: 30)

            ForEach(five, id: \.self) { name in
                let key = "\(today) \(name)"
                let isOn = done.contains(key)
                Button {
                    Haptics.press()
                    var s = done
                    if isOn { s.remove(key) } else { s.insert(key) }
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                        saved = s.joined(separator: ",")
                    }
                } label: {
                    HStack {
                        Text(L(name))
                            .font(.serif(19, .semibold))
                            .foregroundColor(Theme.cream)
                        Spacer()
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 28))
                            .foregroundStyle(Theme.goldGradient)
                            .scaleEffect(isOn ? 1.15 : 1)
                    }
                    .padding(18)
                    .luxuryCard(radius: 20)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - Adhkar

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
    private func period(_ title: String, _ value: Bool) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { evening = value }
        } label: {
            Text(title)
                .font(.serif(17, .semibold))
                .foregroundColor(evening == value ? Theme.onGold : Theme.cream)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .glassPill(selected: evening == value)
        }
        .buttonStyle(PressableStyle())
    }

    var body: some View {
        ToolScreen(title: L("Morning & evening adhkar")) {
            HStack(spacing: 10) {
                period("Morning", false)
                period("Evening", true)
            }

            ForEach(list, id: \.0) { text, goal in
                let count = counts[text] ?? 0
                Button {
                    guard count < goal else { return }
                    counts[text] = count + 1
                    if count + 1 == goal { Haptics.success() } else { Haptics.press() }
                } label: {
                    VStack(spacing: 14) {
                        Text(text)
                            .font(.system(size: 23))
                            .lineSpacing(10)
                            .multilineTextAlignment(.center)
                            .foregroundColor(Theme.cream)
                            .environment(\.layoutDirection, .rightToLeft)
                            .frame(maxWidth: .infinity)
                        ProgressView(value: Double(count), total: Double(goal))
                            .tint(Theme.gold)
                            .animation(.easeOut(duration: 0.2), value: count)
                        HStack(spacing: 6) {
                            if count == goal { Image(systemName: "checkmark.seal.fill") }
                            Text("\(count) / \(goal)").monospacedDigit()
                        }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.goldGradient)
                    }
                    .padding(18)
                    .luxuryCard(radius: 22)
                }
                .buttonStyle(PressableStyle())
            }

            VStack(spacing: 12) {
                Toggle("Morning reminder (6:00)", isOn: $morningOn)
                Toggle("Evening reminder (17:00)", isOn: $eveningOn)
            }
            .foregroundColor(Theme.cream)
            .padding(18)
            .luxuryCard()
        }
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

// MARK: - Ramadan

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
        ToolScreen(title: L("Ramadan")) {
            if now.month == 9 {
                TimelineView(.periodic(from: Date(), by: 1)) { context in
                    Text(next(at: context.date))
                        .font(.serif(24, .bold))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.goldGradient)
                        .padding(24)
                        .frame(maxWidth: .infinity)
                        .luxuryCard(radius: 28)
                }
                VStack(spacing: 14) {
                    Text("Fasting calendar")
                        .font(.serif(18, .semibold))
                        .foregroundColor(Theme.cream)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                        ForEach(1...30, id: \.self) { day in
                            dayButton(day)
                        }
                    }
                }
                .padding(18)
                .luxuryCard()
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(Theme.goldGradient)
                    Text("\(daysLeft)")
                        .font(.system(size: 66, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.cream)
                    Text("days until Ramadan, about")
                        .font(.serif(18, .semibold))
                        .foregroundColor(Theme.cream)
                    Text("The countdown to suhoor and iftar and the fasting calendar appear in Ramadan. The start depends on the moon sighting.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundColor(Theme.cream.opacity(0.65))
                }
                .padding(26)
                .frame(maxWidth: .infinity)
                .luxuryCard(radius: 30)
            }
        }
        .task { await load() }
    }

    private func dayButton(_ day: Int) -> some View {
        let key = "\(now.year ?? 0)-\(day)"
        let done = Set(saved.split(separator: ",").map(String.init))
        let isOn = done.contains(key)
        return Button {
            Haptics.tap()
            var s = done
            if isOn { s.remove(key) } else { s.insert(key) }
            saved = s.joined(separator: ",")
        } label: {
            Text("\(day)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(isOn ? Theme.onGold : Theme.cream)
                .frame(width: 42, height: 42)
                .background(Circle().fill(isOn ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.gold.opacity(0.10))))
        }
        .buttonStyle(PressableStyle())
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

// MARK: - Tafsir

private struct Tafsir: ViewModifier {
    let surah: Int, ayah: Int
    @State private var open = false
    @State private var text = "Loading..."
    func body(content: Content) -> some View {
        content
            .contextMenu { Button("Tafsir") { open = true } }
            .sheet(isPresented: $open) {
                ZStack {
                    LuxuryBackground()
                    ScrollView {
                        Text(text).font(.body).foregroundColor(Theme.cream).padding(20)
                            .luxuryCard().padding(16)
                    }
                }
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
