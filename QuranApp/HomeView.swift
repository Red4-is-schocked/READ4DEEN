import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var prayer: PrayerStore
    @EnvironmentObject private var settings: AppSettings
    @AppStorage("lastReadSurah") private var lastRead = 0
    @AppStorage("lastReadName") private var lastReadName = ""
    @AppStorage("lastReadArabic") private var lastReadArabic = ""

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        header
                        mainContent
                        ExtrasCard()
                        if lastRead > 0 && !lastReadName.isEmpty {
                            continueCard
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SurahRoute.self) { SurahView(route: $0) }
        }
        .onAppear { prayer.start() }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L("As-salamu alaykum"))
                    .font(.serif(30, .bold))
                    .foregroundStyle(Theme.goldGradient)
                if let data = prayer.data {
                    Text(hijriText(data))
                        .font(.subheadline)
                        .foregroundColor(Theme.cream.opacity(0.75))
                }
                if !prayer.placeName.isEmpty {
                    Label(prayer.placeName, systemImage: "location.fill")
                        .font(.caption)
                        .foregroundColor(Theme.gold.opacity(0.9))
                }
            }
            Spacer()
            Menu {
                Section(L("Calculation method")) {
                    ForEach(PrayerStore.methods) { m in
                        Button {
                            prayer.setMethod(m.id)
                        } label: {
                            if prayer.method == m.id {
                                Label(m.name, systemImage: "checkmark")
                            } else {
                                Text(m.name)
                            }
                        }
                    }
                }
                Button {
                    prayer.start(force: true)
                } label: {
                    Label(L("Refresh location"), systemImage: "arrow.clockwise")
                }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .foregroundColor(Theme.gold)
                    .padding(12)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
            }
            Button {
                Haptics.tap()
                settings.showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(Theme.gold)
                    .padding(12)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
            }
        }
        .fadeUp()
    }

    private func hijriText(_ data: PrayerData) -> String {
        let h = data.date.hijri
        let month = Localizer.code == "ar" ? h.month.ar : h.month.en
        return "\(h.day) \(month) \(h.year) \(L("AH"))"
    }

    // MARK: Main content

    @ViewBuilder
    private var mainContent: some View {
        if let data = prayer.data, let schedule = PrayerSchedule(data: data) {
            PrayerPanel(schedule: schedule)
        } else {
            switch prayer.phase {
            case .denied: deniedCard
            case .failed: failedCard
            default: loadingCard
            }
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Theme.gold))
                .scaleEffect(1.3)
            Text(L("Finding your location…"))
                .font(.subheadline)
                .foregroundColor(Theme.cream.opacity(0.7))
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .luxuryCard()
    }

    private var deniedCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "location.slash.fill")
                .font(.system(size: 34))
                .foregroundStyle(Theme.goldGradient)
            Text(L("Location is off"))
                .font(.serif(22, .bold))
                .foregroundColor(Theme.cream)
            Text(L("Allow location access to see accurate prayer times for where you are."))
                .multilineTextAlignment(.center)
                .font(.subheadline)
                .foregroundColor(Theme.cream.opacity(0.7))
            GoldButton(title: L("Open Settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .luxuryCard()
    }

    private var failedCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 34))
                .foregroundStyle(Theme.goldGradient)
            Text(L("Couldn't load prayer times"))
                .font(.serif(22, .bold))
                .foregroundColor(Theme.cream)
            Text(L("Check your connection and location, then try again."))
                .multilineTextAlignment(.center)
                .font(.subheadline)
                .foregroundColor(Theme.cream.opacity(0.7))
            GoldButton(title: L("Try again")) { prayer.start(force: true) }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .luxuryCard()
    }

    // MARK: Continue reading

    private var continueCard: some View {
        NavigationLink(value: SurahRoute(number: lastRead, englishName: lastReadName, arabicName: lastReadArabic)) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("CONTINUE READING"))
                        .font(.system(size: 11, weight: .semibold))
                        .kerning(2.5)
                        .foregroundColor(Theme.gold.opacity(0.8))
                    Text(lastReadName)
                        .font(.serif(22))
                        .foregroundColor(Theme.cream)
                }
                Spacer()
                Text(lastReadArabic)
                    .font(.system(size: 26))
                    .foregroundStyle(Theme.goldGradient)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Theme.gold.opacity(0.7))
            }
            .padding(20)
            .luxuryCard()
        }
        .buttonStyle(PressableStyle())
        .fadeUp()
    }
}

// MARK: - Prayer panel

struct PrayerPanel: View {
    let schedule: PrayerSchedule

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let upcoming = schedule.upcoming(at: now)
            VStack(spacing: 22) {
                HeroCard(schedule: schedule, upcoming: upcoming, now: now)
                TimesCard(schedule: schedule, nextID: upcoming.next.id, now: now)
            }
        }
    }
}

struct HeroCard: View {
    let schedule: PrayerSchedule
    let upcoming: PrayerSchedule.Upcoming
    let now: Date

    @State private var appeared = false

    private var progress: Double {
        let total = upcoming.nextDate.timeIntervalSince(upcoming.previousDate)
        guard total > 0 else { return 0 }
        return min(max(now.timeIntervalSince(upcoming.previousDate) / total, 0), 1)
    }

    private var shownProgress: Double {
        appeared ? progress : 0
    }

    private var remaining: String {
        let secs = max(Int(upcoming.nextDate.timeIntervalSince(now)), 0)
        return String(format: "%02d:%02d:%02d", secs / 3600, (secs % 3600) / 60, secs % 60)
    }

    var body: some View {
        VStack(spacing: 18) {
            Text(L("NEXT PRAYER"))
                .font(.system(size: 12, weight: .semibold))
                .kerning(3)
                .foregroundColor(Theme.gold.opacity(0.85))

            ZStack {
                Circle()
                    .stroke(Theme.gold.opacity(0.14), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: shownProgress)
                    .stroke(AngularGradient(colors: [Theme.goldDeep, Theme.goldLight, Theme.gold],
                                            center: .center),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Theme.gold.opacity(0.5), radius: 8)
                    .animation(.easeInOut(duration: 1.1), value: shownProgress)

                VStack(spacing: 6) {
                    Text(upcoming.next.arabic)
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.goldGradient)
                    Text(L(upcoming.next.name))
                        .font(.serif(34, .bold))
                        .foregroundColor(Theme.cream)
                    Text(schedule.timeString(upcoming.nextDate))
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundColor(Theme.gold)
                    Text(remaining)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.cream.opacity(0.85))
                        .padding(.top, 2)
                }
                .id(upcoming.next.id)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
            .frame(width: 250, height: 250)
            .animation(.easeInOut(duration: 0.6), value: upcoming.next.id)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .luxuryCard(radius: 30)
        .onAppear { appeared = true }
    }
}

struct TimesCard: View {
    let schedule: PrayerSchedule
    let nextID: String
    let now: Date

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(schedule.items.enumerated()), id: \.element.id) { index, item in
                row(item, index: index)
                if index < schedule.items.count - 1 {
                    Rectangle()
                        .fill(Theme.gold.opacity(0.12))
                        .frame(height: 1)
                        .padding(.horizontal, 18)
                }
            }
        }
        .padding(.vertical, 8)
        .luxuryCard()
        .onAppear { appeared = true }
    }

    private func row(_ item: PrayerItem, index: Int) -> some View {
        let isNext = item.id == nextID
        let passed = item.date <= now

        return HStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.gold.opacity(0.12))
                if isNext {
                    Circle().fill(Theme.goldGradient)
                }
                Image(systemName: item.icon)
                    .font(.system(size: 16))
                    .foregroundColor(isNext ? Theme.onGold : Theme.gold)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(L(item.name))
                    .font(.serif(19, .semibold))
                    .foregroundColor(Theme.cream)
                Text(item.arabic)
                    .font(.system(size: 14))
                    .foregroundColor(Theme.gold.opacity(0.8))
            }

            Spacer()

            if isNext {
                Text(L("NEXT"))
                    .font(.system(size: 10, weight: .bold))
                    .kerning(1.5)
                    .foregroundColor(Theme.onGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.goldGradient))
            }

            Text(schedule.timeString(item.date))
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(isNext ? Theme.goldLight : Theme.cream)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.gold.opacity(isNext ? 0.10 : 0))
                .padding(.horizontal, 6)
        )
        .opacity(passed && !isNext ? 0.5 : 1)
        .animation(.easeInOut(duration: 0.5), value: isNext)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 14)
        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(Double(index) * 0.07), value: appeared)
    }
}
