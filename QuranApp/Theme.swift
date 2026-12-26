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

/// The colour themes offered under Appearance. Gold stays the accent in all of them.
enum Palette: String, CaseIterable, Identifiable {
    case emerald, blue, burgundy, black
    var id: String { rawValue }

    static var current = Palette(rawValue: UserDefaults.standard.string(forKey: "palette") ?? "") ?? .emerald

    struct Tone {
        let bgDark, bgMid, card, cardTop, cardBottom, glow, text: UInt32
    }

    var title: String {
        switch self {
        case .emerald: return L("Emerald")
        case .blue: return L("Royal Blue")
        case .burgundy: return L("Burgundy")
        case .black: return L("Matte Black")
        }
    }

    var dark: Tone {
        switch self {
        case .emerald: return Tone(bgDark: 0x03150F, bgMid: 0x072A20, card: 0x0B3A2C, cardTop: 0x0E4535, cardBottom: 0x082A20, glow: 0x1F7A5A, text: 0xF5EFD9)
        case .blue: return Tone(bgDark: 0x040B1F, bgMid: 0x0A1A44, card: 0x11285C, cardTop: 0x17336F, cardBottom: 0x0B1C45, glow: 0x2E5BD0, text: 0xF4F0DF)
        case .burgundy: return Tone(bgDark: 0x1A0409, bgMid: 0x3A0A16, card: 0x4E1020, cardTop: 0x5E1428, cardBottom: 0x35091A, glow: 0xA3233F, text: 0xF8EEDD)
        case .black: return Tone(bgDark: 0x0A0A0A, bgMid: 0x141414, card: 0x1C1C1C, cardTop: 0x232323, cardBottom: 0x141414, glow: 0x5A4A1E, text: 0xF3EEDF)
        }
    }

    var light: Tone {
        switch self {
        case .emerald: return Tone(bgDark: 0xFBF6E6, bgMid: 0xF1E8CB, card: 0xFFFDF5, cardTop: 0xFFFFFB, cardBottom: 0xF5EDD3, glow: 0xBFD9C6, text: 0x0B3A2C)
        case .blue: return Tone(bgDark: 0xF4F7FF, bgMid: 0xDFE7FA, card: 0xFFFFFF, cardTop: 0xFFFFFF, cardBottom: 0xE6ECFB, glow: 0xAFC3F5, text: 0x0D1F4F)
        case .burgundy: return Tone(bgDark: 0xFFF6F2, bgMid: 0xF6E1DF, card: 0xFFFDFB, cardTop: 0xFFFFFF, cardBottom: 0xF9E8E4, glow: 0xEFB8BE, text: 0x4A0C1C)
        case .black: return Tone(bgDark: 0xF7F5EF, bgMid: 0xECE8DC, card: 0xFFFFFF, cardTop: 0xFFFFFF, cardBottom: 0xF1EDE1, glow: 0xE3D3A3, text: 0x141414)
        }
    }
}

enum Theme {
    // Every colour has a dark value and a light value, taken from the chosen palette.
    private static func pick(_ key: KeyPath<Palette.Tone, UInt32>) -> Color {
        Color.dynamic(dark: Palette.current.dark[keyPath: key], light: Palette.current.light[keyPath: key])
    }

    private static func pickUI(_ key: KeyPath<Palette.Tone, UInt32>) -> UIColor {
        UIColor.dynamic(dark: Palette.current.dark[keyPath: key], light: Palette.current.light[keyPath: key])
    }

    static var bgDark: Color { pick(\.bgDark) }
    static var bgMid: Color { pick(\.bgMid) }
    static var card: Color { pick(\.card) }
    static var cardTop: Color { pick(\.cardTop) }
    static var cardBottom: Color { pick(\.cardBottom) }
    static var glowGreen: Color { pick(\.glow) }
    static var cream: Color { pick(\.text) }

    static let gold = Color.dynamic(dark: 0xD4AF37, light: 0x8F6B10)
    static let goldLight = Color.dynamic(dark: 0xF2D98D, light: 0xA87F17)
    static let goldDeep = Color.dynamic(dark: 0xA67C1F, light: 0x6E4F0C)
    /// Text or icons that sit on top of a gold fill.
    static let onGold = Color.dynamic(dark: 0x0C0A04, light: 0xFFF8E1)

    fileprivate static var uiBg: UIColor { pickUI(\.bgDark) }
    fileprivate static var uiCream: UIColor { pickUI(\.text) }
    fileprivate static let uiGold = UIColor.dynamic(dark: 0xD4AF37, light: 0x8F6B10)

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
    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgMid, Theme.bgDark], startPoint: .top, endPoint: .bottom)
            // Slow moving lights give the glass something to bend.
            orb(Theme.gold.opacity(0.24), size: 340, x: drift ? 100 : 160, y: drift ? -310 : -240)
            orb(Theme.glowGreen.opacity(0.50), size: 380, x: drift ? -160 : -90, y: drift ? 90 : 210)
            orb(Theme.goldDeep.opacity(0.20), size: 280, x: drift ? 140 : 50, y: drift ? 340 : 270)
        }
        .ignoresSafeArea()
        .onAppear { if !reduceMotion { drift = true } }
    }

    private func orb(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color, Color.clear], center: .center,
                                 startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .offset(x: x, y: y)
            .animation(.easeInOut(duration: 9).repeatForever(autoreverses: true), value: drift)
            .allowsHitTesting(false)
    }
}

struct LuxuryCard: ViewModifier {
    var radius: CGFloat = 22
    @ObservedObject private var settings = AppSettings.shared

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .liquidGlass(in: shape, tint: Theme.cardTop.opacity(0.45))
            .overlay(
                shape
                    .strokeBorder(LinearGradient(colors: [Theme.goldLight.opacity(0.75),
                                                          Theme.gold.opacity(0.12),
                                                          Theme.goldDeep.opacity(0.45)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 1)
                    .allowsHitTesting(false)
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
                .overlay(Gloss())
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
