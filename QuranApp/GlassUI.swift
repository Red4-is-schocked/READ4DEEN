import SwiftUI
import UIKit

// MARK: - Liquid glass

extension View {
    /// Real Liquid Glass on iOS 26 and later, frosted glass on older versions.
    @ViewBuilder
    func liquidGlass<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            glassEffect(Glass.regular.tint(tint), in: shape)
        } else {
            frostedGlass(in: shape, tint: tint)
        }
        #else
        frostedGlass(in: shape, tint: tint)
        #endif
    }

    private func frostedGlass<S: Shape>(in shape: S, tint: Color?) -> some View {
        background {
            shape.fill(.ultraThinMaterial)
            shape.fill(tint ?? Color.clear)
            shape.fill(LinearGradient(colors: [Color.white.opacity(0.10), Color.clear],
                                      startPoint: .topLeading, endPoint: .center))
        }
    }

    /// Gold when selected, glass when not.
    @ViewBuilder
    func glassPill(selected: Bool) -> some View {
        if selected {
            background(Capsule().fill(Theme.goldGradient))
                .overlay(Gloss())
        } else {
            liquidGlass(in: Capsule(), tint: Theme.cardTop.opacity(0.35))
                .overlay(Capsule().stroke(Theme.gold.opacity(0.35), lineWidth: 1).allowsHitTesting(false))
        }
    }

    func glassCircle() -> some View {
        liquidGlass(in: Circle(), tint: Theme.cardTop.opacity(0.4))
            .overlay(Circle().stroke(Theme.gold.opacity(0.45), lineWidth: 1).allowsHitTesting(false))
    }

    /// Leaves room for the floating tab bar.
    func tabBarSpace() -> some View {
        modifier(TabBarSpace())
    }
}

/// A soft shine across the top of gold buttons.
struct Gloss: View {
    var body: some View {
        Capsule()
            .fill(LinearGradient(colors: [Color.white.opacity(0.28), Color.clear],
                                 startPoint: .top, endPoint: .center))
            .padding(1.5)
            .allowsHitTesting(false)
    }
}

// MARK: - Tabs

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home, quran, dhikr, quotes, friend, hidayah
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return L("Home")
        case .quran: return L("Quran")
        case .dhikr: return L("Dhikr")
        case .quotes: return L("Quotes")
        case .friend: return "Rafiq"
        case .hidayah: return L("Hidayah")
        }
    }

    var icon: String {
        switch self {
        case .home: return "moon.stars.fill"
        case .quran: return "book.fill"
        case .dhikr: return "circle.hexagongrid.fill"
        case .quotes: return "quote.opening"
        case .friend: return "bubble.left.and.bubble.right.fill"
        case .hidayah: return "sparkles"
        }
    }
}

final class BarState: ObservableObject {
    static let shared = BarState()

    @Published var tab: AppTab = .home
    @Published var keyboard = false

    private var tokens: [NSObjectProtocol] = []

    private init() {
        let center = NotificationCenter.default
        tokens = [
            center.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
                self?.keyboard = true
            },
            center.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] _ in
                self?.keyboard = false
            }
        ]
    }
}

private struct TabBarSpaceKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var tabBarSpace: CGFloat {
        get { self[TabBarSpaceKey.self] }
        set { self[TabBarSpaceKey.self] = newValue }
    }
}

struct TabBarSpace: ViewModifier {
    @Environment(\.tabBarSpace) private var space

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: space)
        }
    }
}

struct GlassTabBar: View {
    @ObservedObject private var bar = BarState.shared
    @ObservedObject private var settings = AppSettings.shared
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                let selected = bar.tab == item
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                        bar.tab = item
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .scaleEffect(selected ? 1.12 : 1)
                            .frame(height: 22)
                        Text(item.title)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .foregroundColor(selected ? Theme.onGold : Theme.cream.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background {
                        if selected {
                            Capsule()
                                .fill(Theme.goldGradient)
                                .overlay(Gloss())
                                .matchedGeometryEffect(id: "pill", in: pill)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(item.title)
            }
        }
        .padding(5)
        .liquidGlass(in: Capsule(), tint: Theme.cardBottom.opacity(0.45))
        .overlay(
            Capsule()
                .strokeBorder(LinearGradient(colors: [Theme.goldLight.opacity(0.7), Theme.gold.opacity(0.1), Theme.goldDeep.opacity(0.5)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing),
                              lineWidth: 1)
                .allowsHitTesting(false)
        )
        .shadow(color: Color.black.opacity(0.25), radius: 16, y: 8)
        .frame(maxWidth: 560)
        .padding(.horizontal, 10)
    }
}
