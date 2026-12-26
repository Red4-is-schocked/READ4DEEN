import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var keyDraft = ""

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        AdhanSettingsSection().id(settings.palette)
                        appearanceCard
                        languageCard
                        friendCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle(L("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.bgDark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Done")) { dismiss() }
                }
            }
        }
    }

    private func header(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Theme.goldGradient)
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .kerning(2)
                .foregroundColor(Theme.gold.opacity(0.9))
            Spacer()
        }
    }

    // MARK: Appearance

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(L("Appearance"), icon: "paintpalette.fill")
            HStack(spacing: 10) {
                ForEach(AppTheme.allCases) { option in
                    let selected = settings.theme == option
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.3)) { settings.theme = option }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: option.icon)
                                .font(.system(size: 20))
                            Text(option.title)
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(selected ? Theme.onGold : Theme.cream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(selected ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.gold.opacity(0.08)))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Theme.gold.opacity(selected ? 0 : 0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(PressableStyle())
                }
            }

            GoldRule().padding(.vertical, 2)

            Text(L("Colour theme"))
                .font(.serif(17, .semibold))
                .foregroundColor(Theme.cream)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Palette.allCases) { option in
                    paletteButton(option)
                }
            }
        }
        .padding(18)
        .luxuryCard()
    }

    private func paletteButton(_ option: Palette) -> some View {
        let selected = settings.palette == option
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.4)) { settings.palette = option }
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(LinearGradient(colors: [Color(hex: option.dark.cardTop), Color(hex: option.dark.bgDark)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(Color(hex: 0xD4AF37), lineWidth: 2))
                Text(option.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.goldGradient)
                }
            }
            .padding(10)
            .background(shape.fill(Theme.gold.opacity(selected ? 0.20 : 0.06)))
            .overlay(shape.stroke(Theme.gold.opacity(selected ? 0.9 : 0.25), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: Language

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            header(L("Language"), icon: "globe")
                .padding(.bottom, 8)
            ForEach(Array(AppLanguage.all.enumerated()), id: \.element.id) { index, language in
                let selected = settings.languageCode == language.code
                Button {
                    Haptics.tap()
                    settings.languageCode = language.code
                } label: {
                    HStack {
                        Text(language.native)
                            .font(.serif(18, .medium))
                            .foregroundColor(Theme.cream)
                        Spacer()
                        if selected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.goldGradient)
                        }
                    }
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if index < AppLanguage.all.count - 1 {
                    Rectangle()
                        .fill(Theme.gold.opacity(0.12))
                        .frame(height: 1)
                }
            }
        }
        .padding(18)
        .luxuryCard()
    }

    // MARK: AI friend

    private var friendCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            header(L("AI Friend"), icon: "sparkles")

            Text(L("Gemini API key"))
                .font(.serif(17, .semibold))
                .foregroundColor(Theme.cream)

            SecureField(L("Paste your key here"), text: $keyDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundColor(Theme.cream)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.gold.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.gold.opacity(0.3), lineWidth: 1))

            HStack(spacing: 10) {
                GoldButton(title: L("Save key")) {
                    settings.saveKey(keyDraft)
                    keyDraft = ""
                    Haptics.success()
                }
                .opacity(keyDraft.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
                .disabled(keyDraft.trimmingCharacters(in: .whitespaces).isEmpty)

                if settings.hasKey {
                    Button(role: .destructive) {
                        settings.removeKey()
                    } label: {
                        Text(L("Remove key"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 6)
                }
            }

            Label(settings.hasKey ? L("Key saved on this device") : L("No key saved"),
                  systemImage: settings.hasKey ? "checkmark.seal.fill" : "key")
                .font(.footnote)
                .foregroundColor(settings.hasKey ? Theme.gold : Theme.cream.opacity(0.6))

            if let url = URL(string: "https://aistudio.google.com/apikey") {
                Link(L("Get a free key"), destination: url)
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Theme.gold)
            }

            GoldRule().padding(.vertical, 4)

            Text(L("Mode"))
                .font(.serif(17, .semibold))
                .foregroundColor(Theme.cream)

            HStack(spacing: 8) {
                ForEach(AIMode.allCases) { mode in
                    let selected = settings.aiMode == mode
                    Button {
                        Haptics.tap()
                        settings.aiMode = mode
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mode.icon)
                                .font(.system(size: 18))
                            Text(mode.title)
                                .font(.system(size: 13, weight: .semibold))
                            Text(mode.detail)
                                .font(.system(size: 10))
                                .multilineTextAlignment(.center)
                                .opacity(0.8)
                        }
                        .foregroundColor(selected ? Theme.onGold : Theme.cream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selected ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.gold.opacity(0.08)))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Theme.gold.opacity(selected ? 0 : 0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(PressableStyle())
                }
            }

            Text(L("Model (Balanced mode)"))
                .font(.serif(17, .semibold))
                .foregroundColor(Theme.cream)

            TextField("gemini-flash-latest", text: $settings.geminiModel)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundColor(Theme.cream)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.gold.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.gold.opacity(0.3), lineWidth: 1))

            Text(L("Your key is stored in the iOS Keychain on this device and is only sent to Google to get Rafiq's answers."))
                .font(.caption)
                .foregroundColor(Theme.cream.opacity(0.6))
        }
        .padding(18)
        .luxuryCard()
    }
}
