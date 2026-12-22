import SwiftUI

struct QuoteView: View {
    /// Changes every time the Quotes tab is selected, which loads a fresh verse.
    let trigger: Int

    @EnvironmentObject private var bookmarks: BookmarkStore
    @EnvironmentObject private var settings: AppSettings

    @State private var mood = Mood.any
    @State private var note = ""
    @State private var support = false
    @State private var request = 0
    @State private var storyQuote: Quote?

    @State private var quote: Quote?
    @State private var loading = false
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                VStack(spacing: 8) {
                    moodBar
                    content
                        .frame(maxHeight: .infinity)
                }
            }
            .navigationTitle(L("Quotes"))
        }
        .task { if quote == nil { await loadNew() } }
        .onChange(of: trigger) { _ in
            Task { await loadNew() }
        }
        .sheet(item: $storyQuote) { item in
            StoryShareView(quote: item)
                .appEnvironment()
                .environmentObject(settings)
        }
    }

    private var moodBar: some View {
        VStack(spacing: 8) {
            Text(L("How do you feel?"))
                .font(.footnote)
                .foregroundColor(Theme.cream.opacity(0.75))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Mood.allCases) { option in
                        Button {
                            Haptics.tap()
                            mood = option
                            note = ""
                            support = false
                            Task { await loadNew() }
                        } label: {
                            Text("\(option.emoji) \(option.title)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(mood == option ? Theme.onGold : Theme.cream)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(mood == option ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.card)))
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            if mood != .any && settings.hasKey {
                HStack {
                    TextField(L("Tell me more (optional)"), text: $note)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.go)
                        .onSubmit { Task { await loadNew() } }
                    Button(L("Find my verse")) { Task { await loadNew() } }
                        .font(.footnote.weight(.semibold))
                }
                .padding(.horizontal, 16)
            }
            if support {
                Text(L("You are not alone. If you are in danger or thinking of hurting yourself, call emergency services now or talk to someone you trust."))
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundColor(Theme.cream)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.2)))
                    .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let quote = quote {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Text(L("A VERSE FOR YOU"))
                        .font(.system(size: 12, weight: .semibold))
                        .kerning(3)
                        .foregroundColor(Theme.gold.opacity(0.85))

                    card(quote)
                        .id(quote.id)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        .opacity(loading ? 0.45 : 1)

                    actions(quote)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .padding(.bottom, 24)
            }
        } else if failed {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.goldGradient)
                Text(L("Could not load a verse. Check your connection."))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Theme.cream.opacity(0.75))
                GoldButton(title: L("Try again")) { Task { await loadNew() } }
            }
            .padding(24)
            .luxuryCard()
            .padding()
        } else {
            VStack(spacing: 14) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Theme.gold))
                    .scaleEffect(1.3)
                Text(L("Finding a verse…"))
                    .font(.subheadline)
                    .foregroundColor(Theme.cream.opacity(0.7))
            }
        }
    }

    private func card(_ q: Quote) -> some View {
        VStack(spacing: 20) {
            Text(q.arabic)
                .font(.system(size: 30))
                .lineSpacing(14)
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.cream)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity)
                .environment(\.layoutDirection, .leftToRight)

            GoldRule()

            Text("\(q.surahEnglish) · \(q.surah):\(q.ayah)")
                .font(.system(size: 13, weight: .semibold))
                .kerning(1)
                .foregroundStyle(Theme.goldGradient)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .luxuryCard(radius: 28)
    }

    private func actions(_ q: Quote) -> some View {
        let bookmark = Bookmark(surah: q.surah, ayah: q.ayah, englishName: q.surahEnglish, arabicName: q.surahArabic)
        let saved = bookmarks.contains(bookmark)

        return HStack(spacing: 14) {
            Button {
                Haptics.tap()
                bookmarks.toggle(bookmark)
            } label: {
                Image(systemName: saved ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.goldGradient)
                    .scaleEffect(saved ? 1.15 : 1)
                    .animation(.spring(response: 0.35, dampingFraction: 0.5), value: saved)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
            }
            .buttonStyle(PressableStyle())

            GoldButton(title: L("Another verse")) {
                Haptics.tap()
                Task { await loadNew() }
            }

            Button {
                Haptics.tap()
                storyQuote = q
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.goldGradient)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
            }
        }
    }

    /// Only the newest request may change the screen, so fast taps on moods stay correct.
    private func loadNew() async {
        request += 1
        let mine = request
        loading = true
        failed = false
        let chosen = mood
        let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let next: Quote
            var needsSupport = false
            if chosen == .any {
                next = try await QuranService.randomQuote()
            } else {
                let candidates = chosen.verses.filter { $0 != quote?.id }
                var reference = candidates.randomElement() ?? chosen.verses[0]
                if !words.isEmpty && settings.hasKey {
                    do {
                        let pick = try await GeminiService.pickVerse(mood: chosen, note: words,
                                                                     candidates: candidates, key: settings.apiKey)
                        if candidates.contains(pick.reference) { reference = pick.reference }
                        needsSupport = pick.needsSupport
                    } catch {
                        // The AI could not check the words, so show the support line to be safe.
                        needsSupport = true
                    }
                }
                next = try await QuranService.quote(reference: reference)
            }
            guard mine == request else { return }
            support = needsSupport
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                quote = next
            }
        } catch {
            guard mine == request else { return }
            quote = nil
            failed = true
        }
        loading = false
    }
}
