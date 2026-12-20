import SwiftUI

struct DhikrView: View {
    @EnvironmentObject private var store: DhikrStore

    @State private var kind: Dhikr.Kind = .tasbih
    @State private var selectedID = DhikrCatalog.all[0].id
    @State private var confirmReset = false

    private let targets = [3, 33, 99, 100, 1000, 0]

    private var current: Dhikr {
        DhikrCatalog.all.first { $0.id == selectedID } ?? DhikrCatalog.all[0]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        kindPicker
                        chips
                        counterCard(current)
                        stats(current)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(L("Dhikr"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    menu(current)
                }
            }
            .confirmationDialog(L("Reset this counter?"), isPresented: $confirmReset, titleVisibility: .visible) {
                Button(L("Reset"), role: .destructive) { store.reset(current) }
                Button(L("Cancel"), role: .cancel) {}
            }
        }
    }

    // MARK: Pieces

    private var kindPicker: some View {
        HStack(spacing: 10) {
            kindButton(.tasbih, title: L("Tasbih"))
            kindButton(.istighfar, title: L("Istighfar"))
        }
    }

    private func kindButton(_ value: Dhikr.Kind, title: String) -> some View {
        let selected = kind == value
        return Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                kind = value
                selectedID = DhikrCatalog.items(value)[0].id
            }
        } label: {
            Text(title)
                .font(.serif(17, .semibold))
                .foregroundColor(selected ? Theme.onGold : Theme.cream)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(selected ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.card))
                )
                .overlay(Capsule().stroke(Theme.gold.opacity(selected ? 0 : 0.35), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DhikrCatalog.items(kind)) { item in
                    let selected = item.id == selectedID
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.25)) { selectedID = item.id }
                    } label: {
                        Text(L(item.short))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(selected ? Theme.goldLight : Theme.cream.opacity(0.8))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(selected ? Theme.gold.opacity(0.18) : Theme.card))
                            .overlay(Capsule().stroke(Theme.gold.opacity(selected ? 0.9 : 0.25), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func counterCard(_ d: Dhikr) -> some View {
        let s = store.state(for: d)
        let done = s.target > 0 && s.count >= s.target
        let progress = s.target > 0 ? min(Double(s.count) / Double(s.target), 1) : 0

        return VStack(spacing: 14) {
            Text(d.arabic)
                .font(.system(size: d.arabic.count > 40 ? 26 : 36))
                .lineSpacing(10)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.goldGradient)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(maxWidth: .infinity)
                .environment(\.layoutDirection, .leftToRight)

            Text(d.transliteration)
                .font(.serif(16, .medium))
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.cream)

            Text(L(d.meaning))
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundColor(Theme.cream.opacity(0.7))

            GoldRule().padding(.horizontal, 30)

            Button {
                let completed = store.tap(d)
                if completed { Haptics.success() } else { Haptics.press() }
            } label: {
                ZStack {
                    Circle()
                        .stroke(Theme.gold.opacity(0.14), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(AngularGradient(colors: [Theme.goldDeep, Theme.goldLight, Theme.gold],
                                                center: .center),
                                style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: Theme.gold.opacity(0.45), radius: 8)
                        .animation(.easeOut(duration: 0.25), value: progress)
                    Circle()
                        .fill(Theme.goldGradient)
                        .padding(22)
                        .shadow(color: Theme.gold.opacity(0.35), radius: 14, x: 0, y: 6)
                    VStack(spacing: 2) {
                        Text("\(s.count)")
                            .font(.system(size: 64, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(Theme.onGold)
                            .contentTransition(.numericText())
                            .animation(.easeOut(duration: 0.2), value: s.count)
                        if s.target > 0 {
                            Text("/ \(s.target)")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundColor(Theme.onGold.opacity(0.75))
                        }
                    }
                }
                .frame(width: 240, height: 240)
                .contentShape(Circle())
            }
            .buttonStyle(PressableStyle())

            Label(L("Round complete"), systemImage: "checkmark.seal.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.goldGradient)
                .opacity(done ? 1 : 0)
                .animation(.easeInOut(duration: 0.3), value: done)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .luxuryCard(radius: 28)
    }

    private func stats(_ d: Dhikr) -> some View {
        let s = store.state(for: d)
        return HStack(spacing: 12) {
            statBox(title: L("Count"), value: s.count)
            statBox(title: L("Rounds"), value: s.rounds)
            statBox(title: L("Total"), value: s.total)
        }
    }

    private func statBox(title: String, value: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.goldGradient)
            Text(title)
                .font(.caption)
                .foregroundColor(Theme.cream.opacity(0.65))
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .luxuryCard(radius: 16)
    }

    private func menu(_ d: Dhikr) -> some View {
        let s = store.state(for: d)
        return Menu {
            Section(L("Target")) {
                ForEach(targets, id: \.self) { t in
                    Button {
                        store.setTarget(t, for: d)
                    } label: {
                        let name = t == 0 ? L("No limit") : "\(t)"
                        if s.target == t {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                }
            }
            Button(role: .destructive) {
                confirmReset = true
            } label: {
                Label(L("Reset"), systemImage: "arrow.counterclockwise")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }
}
