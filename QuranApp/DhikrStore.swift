import Foundation

struct Dhikr: Identifiable, Hashable {
    enum Kind { case tasbih, istighfar }

    let id: String
    let kind: Kind
    let short: String
    let transliteration: String
    let arabic: String
    let meaning: String        // English text, translated with L()
    let defaultTarget: Int
}

enum DhikrCatalog {
    static let all: [Dhikr] = [
        Dhikr(id: "subhanallah", kind: .tasbih, short: "SubhanAllah",
              transliteration: "Subhan Allah", arabic: "سُبْحَانَ ٱللَّهِ",
              meaning: "Glory be to Allah", defaultTarget: 33),
        Dhikr(id: "alhamdulillah", kind: .tasbih, short: "Alhamdulillah",
              transliteration: "Alhamdu lillah", arabic: "ٱلْحَمْدُ لِلَّهِ",
              meaning: "All praise is for Allah", defaultTarget: 33),
        Dhikr(id: "allahuakbar", kind: .tasbih, short: "Allahu Akbar",
              transliteration: "Allahu Akbar", arabic: "ٱللَّهُ أَكْبَرُ",
              meaning: "Allah is the Greatest", defaultTarget: 34),
        Dhikr(id: "lailaha", kind: .tasbih, short: "La ilaha illa Allah",
              transliteration: "La ilaha illa Allah", arabic: "لَا إِلَٰهَ إِلَّا ٱللَّهُ",
              meaning: "There is no god but Allah", defaultTarget: 100),
        Dhikr(id: "bihamdih", kind: .tasbih, short: "SubhanAllahi wa bihamdihi",
              transliteration: "Subhan Allahi wa bihamdihi", arabic: "سُبْحَانَ ٱللَّهِ وَبِحَمْدِهِ",
              meaning: "Glory and praise be to Allah", defaultTarget: 100),
        Dhikr(id: "hawqala", kind: .tasbih, short: "La hawla",
              transliteration: "La hawla wa la quwwata illa billah", arabic: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ",
              meaning: "There is no power nor strength except with Allah", defaultTarget: 100),
        Dhikr(id: "salawat", kind: .tasbih, short: "Salawat",
              transliteration: "Allahumma salli 'ala Muhammad", arabic: "ٱللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ",
              meaning: "O Allah, send blessings upon Muhammad", defaultTarget: 100),

        Dhikr(id: "astaghfirullah", kind: .istighfar, short: "Astaghfirullah",
              transliteration: "Astaghfirullah", arabic: "أَسْتَغْفِرُ ٱللَّهَ",
              meaning: "I seek Allah's forgiveness", defaultTarget: 100),
        Dhikr(id: "istighfarfull", kind: .istighfar, short: "Full istighfar",
              transliteration: "Astaghfirullah al-'Azeem alladhi la ilaha illa huwa al-Hayyul-Qayyum wa atubu ilayh",
              arabic: "أَسْتَغْفِرُ ٱللَّهَ ٱلْعَظِيمَ ٱلَّذِي لَا إِلَٰهَ إِلَّا هُوَ ٱلْحَيَّ ٱلْقَيُّومَ وَأَتُوبُ إِلَيْهِ",
              meaning: "I seek forgiveness from Allah the Almighty, there is no god but He, the Ever-Living, the Sustainer, and I repent to Him",
              defaultTarget: 3),
        Dhikr(id: "rabbighfir", kind: .istighfar, short: "Rabbi ighfir li",
              transliteration: "Rabbi ighfir li", arabic: "رَبِّ ٱغْفِرْ لِي",
              meaning: "My Lord, forgive me", defaultTarget: 100)
    ]

    static func items(_ kind: Dhikr.Kind) -> [Dhikr] {
        all.filter { $0.kind == kind }
    }
}

struct DhikrState: Codable {
    var count = 0
    var total = 0
    var rounds = 0
    var target = 33
}

final class DhikrStore: ObservableObject {
    @Published private(set) var states: [String: DhikrState] = [:]
    private let key = "dhikr.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: DhikrState].self, from: data) {
            states = decoded
        }
    }

    func state(for dhikr: Dhikr) -> DhikrState {
        states[dhikr.id] ?? DhikrState(count: 0, total: 0, rounds: 0, target: dhikr.defaultTarget)
    }

    /// Adds one to the counter. Returns true when this tap completed a round.
    @discardableResult
    func tap(_ dhikr: Dhikr) -> Bool {
        var s = state(for: dhikr)
        if s.target > 0 && s.count >= s.target { s.count = 0 }
        s.count += 1
        s.total += 1
        var completed = false
        if s.target > 0 && s.count == s.target {
            s.rounds += 1
            completed = true
        }
        states[dhikr.id] = s
        save()
        return completed
    }

    func reset(_ dhikr: Dhikr) {
        var s = state(for: dhikr)
        s.count = 0
        s.rounds = 0
        states[dhikr.id] = s
        save()
    }

    func setTarget(_ target: Int, for dhikr: Dhikr) {
        var s = state(for: dhikr)
        s.target = target
        if target > 0 && s.count > target { s.count = 0 }
        states[dhikr.id] = s
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(states) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
