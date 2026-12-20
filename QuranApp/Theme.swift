import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }

    /// A colour that switches automatically between the dark and light theme.
    static func dynamic(dark: UInt32, light: UInt32) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }
}

extension Color {
    static func dynamic(dark: UInt32, light: UInt32) -> Color {
        Color(uiColor: UIColor.dynamic(dark: dark, light: light))
    }
}

extension Font {
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

enum Theme {
    // Every colour below has a dark value and a light value.
    static let bgDark = Color.dynamic(dark: 0x03150F, light: 0xFBF6E6)
    static let bgMid = Color.dynamic(dark: 0x072A20, light: 0xF1E8CB)
    static let card = Color.dynamic(dark: 0x0B3A2C, light: 0xFFFDF5)
    static let gold = Color.dynamic(dark: 0xD4AF37, light: 0x8F6B10)
    static let goldLight = Color.dynamic(dark: 0xF2D98D, light: 0xA87F17)
    static let goldDeep = Color.dynamic(dark: 0xA67C1F, light: 0x6E4F0C)
    static let cream = Color.dynamic(dark: 0xF5EFD9, light: 0x0B3A2C)
    /// Text or icons that sit on top of a gold fill.
    static let onGold = Color.dynamic(dark: 0x03150F, light: 0xFFF8E1)

    fileprivate static let uiBg = UIColor.dynamic(dark: 0x03150F, light: 0xFBF6E6)
    fileprivate static let uiGold = UIColor.dynamic(dark: 0xD4AF37, light: 0x8F6B10)
    fileprivate static let uiCream = UIColor.dynamic(dark: 0xF5EFD9, light: 0x0B3A2C)

    static let cardTop = Color.dynamic(dark: 0x0E4535, light: 0xFFFFFB)
    static let cardBottom = Color.dynamic(dark: 0x082A20, light: 0xF5EDD3)
    static let glowGreen = Color.dynamic(dark: 0x1F7A5A, light: 0xBFD9C6)
    static let shadow = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor.black.withAlphaComponent(0.35)
        : UIColor.black.withAlphaComponent(0.10) })

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [goldLight, gold, goldDeep],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private static func serifFont(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }

    static func applyAppearance() {
        let goldUI = uiGold
        let bgUI = uiBg

        let standard = UINavigationBarAppearance()
        standard.configureWithOpaqueBackground()
        standard.backgroundColor = bgUI.withAlphaComponent(0.96)
        standard.shadowColor = goldUI.withAlphaComponent(0.25)
        standard.titleTextAttributes = [.foregroundColor: goldUI, .font: serifFont(18, .semibold)]
        standard.largeTitleTextAttributes = [.foregroundColor: goldUI, .font: serifFont(34, .bold)]

        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        edge.titleTextAttributes = [.foregroundColor: goldUI, .font: serifFont(18, .semibold)]
        edge.largeTitleTextAttributes = [.foregroundColor: goldUI, .font: serifFont(34, .bold)]

        UINavigationBar.appearance().standardAppearance = standard
        UINavigationBar.appearance().compactAppearance = standard
        UINavigationBar.appearance().scrollEdgeAppearance = edge
        UINavigationBar.appearance().tintColor = goldUI

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = bgUI.withAlphaComponent(0.97)
        tab.shadowColor = goldUI.withAlphaComponent(0.25)
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        UITabBar.appearance().unselectedItemTintColor = uiCream.withAlphaComponent(0.45)
    }
}

struct LuxuryBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgMid, Theme.bgDark], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.gold.opacity(0.14), Color.clear],
                           center: .topTrailing, startRadius: 10, endRadius: 380)
            RadialGradient(colors: [Theme.glowGreen.opacity(0.25), Color.clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct LuxuryCard: ViewModifier {
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: [Theme.cardTop.opacity(0.95),
                                              Theme.cardBottom.opacity(0.95)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(LinearGradient(colors: [Theme.goldLight.opacity(0.8),
                                                              Theme.gold.opacity(0.15),
                                                              Theme.goldDeep.opacity(0.5)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing),
                                      lineWidth: 1)
                )
                .shadow(color: Theme.shadow, radius: 14, x: 0, y: 8)
        )
    }
}

extension View {
    func luxuryCard(radius: CGFloat = 22) -> some View {
        modifier(LuxuryCard(radius: radius))
    }

    func fadeUp() -> some View {
        modifier(FadeUp())
    }
}

struct FadeUp: ViewModifier {
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 18)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
                    shown = true
                }
            }
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct GoldRule: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(LinearGradient(colors: [Color.clear, Theme.gold.opacity(0.7)],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
            Image(systemName: "diamond.fill")
                .font(.system(size: 6))
                .foregroundColor(Theme.gold)
            Rectangle()
                .fill(LinearGradient(colors: [Theme.gold.opacity(0.7), Color.clear],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
        }
    }
}

struct NumberBadge: View {
    let number: Int

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Theme.goldGradient, lineWidth: 1.3)
                .frame(width: 30, height: 30)
                .rotationEffect(.degrees(45))
            Text("\(number)")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(Theme.goldLight)
        }
        .frame(width: 44, height: 44)
    }
}

struct GoldButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(Theme.onGold)
                .padding(.horizontal, 26)
                .padding(.vertical, 12)
                .background(Capsule().fill(Theme.goldGradient))
        }
        .buttonStyle(PressableStyle())
    }
}

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func press() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
