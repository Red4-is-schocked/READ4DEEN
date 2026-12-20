import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var bookmarks: BookmarkStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                if bookmarks.items.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 40))
                            .foregroundStyle(Theme.goldGradient)
                        Text(L("No saved ayahs yet"))
                            .font(.serif(22, .bold))
                            .foregroundColor(Theme.cream)
                        Text(L("Tap the bookmark icon on any ayah to keep it here."))
                            .multilineTextAlignment(.center)
                            .font(.subheadline)
                            .foregroundColor(Theme.cream.opacity(0.65))
                    }
                    .padding(32)
                    .fadeUp()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(bookmarks.items) { b in
                                card(b)
                                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle(L("Saved"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Done")) { dismiss() }
                }
            }
            .navigationDestination(for: SurahRoute.self) { SurahView(route: $0) }
        }
    }

    private func card(_ b: Bookmark) -> some View {
        HStack(spacing: 12) {
            NavigationLink(value: SurahRoute(number: b.surah, englishName: b.englishName,
                                             arabicName: b.arabicName, focusAyah: b.ayah)) {
                HStack(spacing: 12) {
                    NumberBadge(number: b.ayah)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(b.englishName)
                            .font(.serif(18, .semibold))
                            .foregroundColor(Theme.cream)
                        Text("\(L("Ayah")) \(b.ayah)")
                            .font(.caption)
                            .foregroundColor(Theme.cream.opacity(0.6))
                    }
                    Spacer()
                    Text(b.arabicName)
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.goldGradient)
                }
            }
            .buttonStyle(PressableStyle())

            Button {
                Haptics.tap()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    bookmarks.toggle(b)
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.gold.opacity(0.75))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(PressableStyle())
        }
        .padding(14)
        .luxuryCard(radius: 18)
    }
}
