import SwiftUI

struct QuoteView: View {
    /// Changes every time the Quotes tab is selected, which loads a fresh verse.
    let trigger: Int

    @EnvironmentObject private var bookmarks: BookmarkStore

    @State private var quote: Quote?
    @State private var loading = false
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                content
            }
            .navigationTitle(L("Quotes"))
        }
        .task { if quote == nil { await loadNew() } }
        .onChange(of: trigger) { _ in
            Task { await loadNew() }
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

            Text(q.translation)
                .font(.system(size: 17, design: .serif))
                .italic()
                .lineSpacing(5)
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.cream.opacity(0.82))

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

            ShareLink(item: shareText(q)) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.goldGradient)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
            }
        }
    }

    private func shareText(_ q: Quote) -> String {
        "\(q.arabic)\n\n\(q.translation)\n\n— \(q.surahEnglish) \(q.surah):\(q.ayah)\nRead4Deen"
    }

    private func loadNew() async {
        guard !loading else { return }
        loading = true
        failed = false
        do {
            let next = try await QuranService.randomQuote()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                quote = next
            }
        } catch {
            if quote == nil { failed = true }
        }
        loading = false
    }
}
