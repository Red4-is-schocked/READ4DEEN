import Foundation

struct PrayerResponse: Codable {
    let data: PrayerData
}

struct PrayerData: Codable {
    let timings: [String: String]
    let date: PrayerDate
    let meta: PrayerMeta
}

struct PrayerDate: Codable {
    let hijri: HijriDate
}

struct HijriDate: Codable {
    let day: String
    let month: HijriMonth
    let year: String
}

struct HijriMonth: Codable {
    let en: String
    let ar: String
}

struct PrayerMeta: Codable {
    let timezone: String
}

struct CalcMethod: Identifiable {
    let id: Int
    let name: String
}

struct PrayerItem: Identifiable, Equatable {
    let id: String
    let name: String
    let arabic: String
    let icon: String
    let date: Date
    let isPrayer: Bool
}

struct PrayerSchedule {
    struct Upcoming {
        let next: PrayerItem
        let nextDate: Date
        let previousDate: Date
    }

    private struct Def {
        let key: String
        let name: String
        let arabic: String
        let icon: String
        let isPrayer: Bool
    }

    private static let defs: [Def] = [
        Def(key: "Fajr", name: "Fajr", arabic: "الفجر", icon: "moon.stars.fill", isPrayer: true),
        Def(key: "Sunrise", name: "Sunrise", arabic: "الشروق", icon: "sunrise.fill", isPrayer: false),
        Def(key: "Dhuhr", name: "Dhuhr", arabic: "الظهر", icon: "sun.max.fill", isPrayer: true),
        Def(key: "Asr", name: "Asr", arabic: "العصر", icon: "cloud.sun.fill", isPrayer: true),
        Def(key: "Maghrib", name: "Maghrib", arabic: "المغرب", icon: "sunset.fill", isPrayer: true),
        Def(key: "Isha", name: "Isha", arabic: "العشاء", icon: "moon.fill", isPrayer: true)
    ]

    let items: [PrayerItem]
    let timeZone: TimeZone
    private let formatter: DateFormatter

    init?(data: PrayerData, now: Date = Date()) {
        let tz = TimeZone(identifier: data.meta.timezone) ?? TimeZone.current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz

        var built: [PrayerItem] = []
        for def in PrayerSchedule.defs {
            guard let raw = data.timings[def.key],
                  let date = PrayerSchedule.date(from: raw, calendar: calendar, day: now) else { continue }
            built.append(PrayerItem(id: def.key, name: def.name, arabic: def.arabic,
                                    icon: def.icon, date: date, isPrayer: def.isPrayer))
        }
        guard built.count == PrayerSchedule.defs.count else { return nil }

        let f = DateFormatter()
        f.timeZone = tz
        f.locale = Locale.current
        f.dateFormat = DateFormatter.dateFormat(fromTemplate: "jmm", options: 0, locale: Locale.current) ?? "HH:mm"

        self.items = built
        self.timeZone = tz
        self.formatter = f
    }

    private static func date(from raw: String, calendar: Calendar, day: Date) -> Date? {
        let parts = raw.prefix(5).split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        return calendar.date(bySettingHour: h, minute: m, second: 0, of: day)
    }

    func timeString(_ date: Date) -> String {
        formatter.string(from: date)
    }

    func upcoming(at now: Date) -> Upcoming {
        let prayers = items.filter { $0.isPrayer }
        if let next = prayers.first(where: { $0.date > now }) {
            let previous = prayers.last(where: { $0.date <= now })?.date
                ?? prayers[prayers.count - 1].date.addingTimeInterval(-86400)
            return Upcoming(next: next, nextDate: next.date, previousDate: previous)
        }
        // After Isha: next is tomorrow's Fajr (today's Fajr + 24h is accurate to within a couple of minutes).
        let fajr = prayers[0]
        return Upcoming(next: fajr,
                        nextDate: fajr.date.addingTimeInterval(86400),
                        previousDate: prayers[prayers.count - 1].date)
    }
}
