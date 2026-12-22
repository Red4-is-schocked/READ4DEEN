import SwiftUI
import PhotosUI

/// Your Facebook App ID (numbers only). Instagram needs it to open the story editor directly.
/// Get one free at https://developers.facebook.com/apps and paste it between the quotes.
let facebookAppID = "1454101636709086"

enum StoryStyle: String, CaseIterable, Identifiable {
    case emerald, night, sand, rose
    var id: String { rawValue }

    var colors: [Color] {
        switch self {
        case .emerald: return [Color(red: 0.03, green: 0.25, blue: 0.18), Color(red: 0.01, green: 0.09, blue: 0.07)]
        case .night: return [Color(red: 0.11, green: 0.14, blue: 0.32), Color(red: 0.02, green: 0.02, blue: 0.08)]
        case .sand: return [Color(red: 0.72, green: 0.55, blue: 0.28), Color(red: 0.30, green: 0.20, blue: 0.09)]
        case .rose: return [Color(red: 0.55, green: 0.22, blue: 0.33), Color(red: 0.18, green: 0.05, blue: 0.12)]
        }
    }
}

struct StoryBackground: View {
    let style: StoryStyle
    let photo: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(colors: style.colors, startPoint: .top, endPoint: .bottom)
            if let photo = photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 360, height: 640)
                Color.black.opacity(0.3)
            }
        }
        .frame(width: 360, height: 640)
        .clipped()
    }
}

/// The verse card. In Instagram it is a sticker you can move and resize.
struct StoryCard: View {
    let quote: Quote
    let translation: String
    let rtlTranslation: Bool
    let showArabic: Bool
    let textScale: Double

    private var fit: Double {
        let length = (showArabic ? quote.arabic.count : 0) + translation.count
        return min(1, max(0.55, (260 / Double(max(length, 1))).squareRoot()))
    }

    var body: some View {
        VStack(spacing: 16) {
            if showArabic {
                Text(quote.arabic)
                    .font(.system(size: 28 * fit * textScale))
                    .lineSpacing(8)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            if !translation.isEmpty {
                Text(translation)
                    .font(.system(size: 19 * fit * textScale, design: .serif))
                    .environment(\.layoutDirection, rtlTranslation ? .rightToLeft : .leftToRight)
            }
            Text("\(quote.surahEnglish) · \(quote.surah):\(quote.ayah)  |  Read4Deen")
                .font(.system(size: 11, weight: .semibold))
                .opacity(0.75)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .foregroundColor(.white)
        .padding(22)
        .frame(width: 300)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.black.opacity(0.5)))
    }
}

struct StoryShareView: View {
    let quote: Quote

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var style = StoryStyle.emerald
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var language = "en"
    @State private var translation = ""
    @State private var failed = false
    @State private var showArabic = true
    @State private var showTranslation = true
    @State private var textScale = 1.0
    @State private var shared: SharedImage?

    private struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    private var card: StoryCard {
        StoryCard(quote: quote,
                  translation: showTranslation ? translation : "",
                  rtlTranslation: AppLanguage.find(language).rtl,
                  showArabic: showArabic || !showTranslation,
                  textScale: textScale)
    }

    private var ready: Bool { !showTranslation || !translation.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        StoryBackground(style: style, photo: photo)
                        card
                    }
                    .frame(width: 360, height: 640)
                    .scaleEffect(0.7)
                    .frame(width: 252, height: 448)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    HStack(spacing: 14) {
                        ForEach(StoryStyle.allCases) { option in
                            Button {
                                style = option
                                photo = nil
                                photoItem = nil
                            } label: {
                                Circle()
                                    .fill(LinearGradient(colors: option.colors, startPoint: .top, endPoint: .bottom))
                                    .frame(width: 36, height: 36)
                                    .overlay(Circle().stroke(Color.primary, lineWidth: option == style && photo == nil ? 2 : 0))
                            }
                        }
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Label(L("My photo"), systemImage: "photo")
                        }
                    }

                    Toggle(L("Show Arabic"), isOn: $showArabic)
                        .disabled(!showTranslation)
                    Toggle(L("Show translation"), isOn: $showTranslation)
                    if showTranslation {
                        Picker(L("Translation"), selection: $language) {
                            ForEach(AppLanguage.all) { Text($0.native).tag($0.code) }
                        }
                        .pickerStyle(.menu)
                        if failed {
                            Text(L("Could not load the translation. Choose the language again."))
                                .font(.footnote)
                                .foregroundColor(.red)
                        }
                    }
                    HStack {
                        Text(L("Text size"))
                        Slider(value: $textScale, in: 0.8...1.2)
                    }

                    GoldButton(title: L("Share to Instagram Story")) { shareToInstagram() }
                        .disabled(!ready)
                        .opacity(ready ? 1 : 0.45)
                    Button(L("More options")) { shared = SharedImage(image: fullStory()) }
                        .disabled(!ready)
                }
                .padding(18)
            }
            .navigationTitle(L("Instagram Story"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Done")) { dismiss() }
                }
            }
        }
        .onAppear {
            language = settings.languageCode
            showTranslation = language != "ar"
        }
        .task(id: language) { await loadTranslation() }
        .onChange(of: photoItem) { item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    photo = UIImage(data: data)
                }
            }
        }
        .sheet(item: $shared) { ActivityView(items: [$0.image]) }
    }

    private func loadTranslation() async {
        translation = ""
        failed = false
        let code = language
        do {
            let text = try await QuranService.translation(reference: "\(quote.surah):\(quote.ayah)",
                                                          edition: AppLanguage.find(code).edition)
            if code == language { translation = text }
        } catch {
            if code == language && !Task.isCancelled { failed = true }
        }
    }

    @MainActor
    private func render<V: View>(_ view: V) -> UIImage {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        return renderer.uiImage ?? UIImage()
    }

    /// Background and card in one picture, for the normal iOS share sheet.
    @MainActor
    private func fullStory() -> UIImage {
        render(ZStack {
            StoryBackground(style: style, photo: photo)
            card
        })
    }

    @MainActor
    private func shareToInstagram() {
        guard !facebookAppID.isEmpty,
              let url = URL(string: "instagram-stories://share?source_application=\(facebookAppID)"),
              UIApplication.shared.canOpenURL(url),
              let background = render(StoryBackground(style: style, photo: photo)).pngData(),
              let sticker = render(card).pngData() else {
            // No App ID yet, or Instagram is not installed.
            shared = SharedImage(image: fullStory())
            return
        }
        UIPasteboard.general.setItems(
            [["com.instagram.sharedSticker.backgroundImage": background,
              "com.instagram.sharedSticker.stickerImage": sticker]],
            options: [.expirationDate: Date().addingTimeInterval(300)])
        UIApplication.shared.open(url)
    }
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
