import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var title: String {
        switch self {
        case .system: return L("System")
        case .light: return L("Light")
        case .dark: return L("Dark")
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

/// How Rafiq answers: quick and short, everyday, or thorough.
enum AIMode: String, CaseIterable, Identifiable {
    case fast, balanced, deep
    var id: String { rawValue }

    var title: String {
        switch self {
        case .fast: return L("Fast")
        case .balanced: return L("Balanced")
        case .deep: return L("Deep")
        }
    }

    var detail: String {
        switch self {
        case .fast: return L("Quick, short answers")
        case .balanced: return L("Everyday answers")
        case .deep: return L("Thorough answers")
        }
    }

    var icon: String {
        switch self {
        case .fast: return "bolt.fill"
        case .balanced: return "scale.3d"
        case .deep: return "brain.head.profile"
        }
    }

    /// nil means "use the model typed in Settings".
    var modelOverride: String? {
        switch self {
        case .fast: return "gemini-flash-lite-latest"
        case .balanced: return nil
        case .deep: return "gemini-pro-latest"
        }
    }

    var styleHint: String {
        switch self {
        case .fast: return "MODE: FAST. Answer in one to three short sentences. No preamble, no lists. Add detail only if the person asks for it."
        case .balanced: return "MODE: BALANCED. Follow the STYLE section above."
        case .deep: return "MODE: DEEP. Be thorough: explain the reasoning, mention scholarly views where they differ, and give evidence from the Quran and sunnah you are sure of. Up to about eight short paragraphs."
        }
    }
}

struct AppLanguage: Identifiable, Hashable {
    let code: String
    let native: String
    let edition: String      // AlQuran Cloud translation edition shown under the Arabic text
    let aiName: String       // language name given to the AI friend
    let rtl: Bool
    var id: String { code }

    static let all: [AppLanguage] = [
        AppLanguage(code: "en", native: "English", edition: "en.sahih", aiName: "English", rtl: false),
        AppLanguage(code: "ar", native: "العربية", edition: "ar.muyassar", aiName: "Arabic", rtl: true),
        AppLanguage(code: "fr", native: "Français", edition: "fr.hamidullah", aiName: "French", rtl: false),
        AppLanguage(code: "tr", native: "Türkçe", edition: "tr.diyanet", aiName: "Turkish", rtl: false),
        AppLanguage(code: "ur", native: "اردو", edition: "ur.jalandhry", aiName: "Urdu", rtl: true),
        AppLanguage(code: "id", native: "Bahasa Indonesia", edition: "id.indonesian", aiName: "Indonesian", rtl: false)
    ]

    static func find(_ code: String) -> AppLanguage {
        all.first { $0.code == code } ?? all[0]
    }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard
    private let keyAccount = "geminiKey"

    @Published var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: "appTheme") }
    }

    @Published var palette: Palette {
        didSet {
            defaults.set(palette.rawValue, forKey: "palette")
            Palette.current = palette
            Theme.applyAppearance()
        }
    }

    @Published var languageCode: String {
        didSet {
            defaults.set(languageCode, forKey: "appLanguage")
            Localizer.code = languageCode
        }
    }

    @Published var geminiModel: String {
        didSet { defaults.set(geminiModel, forKey: "geminiModel") }
    }

    @Published var aiMode: AIMode {
        didSet { defaults.set(aiMode.rawValue, forKey: "aiMode") }
    }

    @Published private(set) var hasKey: Bool
    @Published var showSettings = false

    var isRTL: Bool { AppLanguage.find(languageCode).rtl }

    var apiKey: String { Keychain.get(keyAccount) ?? "" }

    private init() {
        let store = UserDefaults.standard
        theme = AppTheme(rawValue: store.string(forKey: "appTheme") ?? "") ?? .system

        palette = Palette.current

        let saved = store.string(forKey: "appLanguage")
        let device = Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "en"
        let chosen = saved ?? device
        let code = AppLanguage.all.contains { $0.code == chosen } ? chosen : "en"
        languageCode = code
        Localizer.code = code

        aiMode = AIMode(rawValue: store.string(forKey: "aiMode") ?? "") ?? .balanced
        geminiModel = store.string(forKey: "geminiModel") ?? "gemini-flash-latest"
        hasKey = !(Keychain.get("geminiKey") ?? "").isEmpty
    }

    func saveKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Keychain.set(trimmed, for: keyAccount)
        hasKey = true
    }

    func removeKey() {
        Keychain.delete(keyAccount)
        hasKey = false
    }
}

/// Applies the chosen theme and text direction to a view tree (also used inside sheets).
struct AppEnvironment: ViewModifier {
    @EnvironmentObject private var settings: AppSettings

    func body(content: Content) -> some View {
        content
            .environment(\.layoutDirection, settings.isRTL ? .rightToLeft : .leftToRight)
            .preferredColorScheme(settings.theme.scheme)
            .tint(Theme.gold)
    }
}

extension View {
    func appEnvironment() -> some View {
        modifier(AppEnvironment())
    }
}
