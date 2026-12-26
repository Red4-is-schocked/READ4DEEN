import SwiftUI

func renderMarkdown(_ text: String) -> AttributedString {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
}

struct Shake: GeometryEffect {
    var amount: CGFloat = 9
    var shakes: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakes), y: 0))
    }
}

/// Shown instead of an answer when the question is not about Islam or deen.
struct AngryFace: View {
    @State private var t: CGFloat = 0

    var body: some View {
        Text("😠")
            .font(.system(size: 58))
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.red.opacity(0.16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.red.opacity(0.55), lineWidth: 1)
                    )
            )
            .modifier(Shake(animatableData: t))
            .onAppear {
                withAnimation(.linear(duration: 0.7)) { t = 1 }
            }
    }
}

struct FriendView: View {
    @EnvironmentObject private var chat: FriendChat
    @EnvironmentObject private var settings: AppSettings

    @State private var draft = ""
    @FocusState private var focused: Bool
    @State private var showChats = false

    var body: some View {
        NavigationStack {
            ZStack {
                LuxuryBackground()
                if settings.hasKey {
                    conversation
                } else {
                    setupCard
                }
            }
            .tabBarSpace()
            .navigationTitle("Rafiq")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if settings.hasKey {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Menu {
                            ForEach(AIMode.allCases) { mode in
                                Button {
                                    Haptics.tap()
                                    settings.aiMode = mode
                                } label: {
                                    if settings.aiMode == mode {
                                        Label("\(mode.title) · \(mode.detail)", systemImage: "checkmark")
                                    } else {
                                        Label("\(mode.title) · \(mode.detail)", systemImage: mode.icon)
                                    }
                                }
                            }
                        } label: {
                            Label(settings.aiMode.title, systemImage: settings.aiMode.icon)
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
                if settings.hasKey {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button {
                            Haptics.tap()
                            showChats = true
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                        .accessibilityLabel(L("Chats"))

                        Button {
                            Haptics.tap()
                            chat.newChat()
                        } label: {
                            Image(systemName: "square.and.pencil")
                        }
                        .accessibilityLabel(L("New chat"))
                    }
                }
            }
            .sheet(isPresented: $showChats) {
                ChatListView()
                    .appEnvironment()
                    .environmentObject(chat)
                    .environmentObject(settings)
            }
        }
    }

    // MARK: No key yet

    private var setupCard: some View {
        VStack(spacing: 16) {
            Text("🤲")
                .font(.system(size: 54))
            Text(L("Meet Rafiq"))
                .font(.serif(24, .bold))
                .foregroundColor(Theme.cream)
            Text(L("Rafiq is your Muslim friend. Ask about the Quran, hadith, prayer, duas and daily life as a Muslim. Add your Gemini API key to start."))
                .multilineTextAlignment(.center)
                .font(.subheadline)
                .foregroundColor(Theme.cream.opacity(0.75))
            GoldButton(title: L("Open Settings")) {
                settings.showSettings = true
            }
            if let url = URL(string: "https://aistudio.google.com/apikey") {
                Link(L("Get a free key"), destination: url)
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Theme.gold)
            }
        }
        .padding(26)
        .luxuryCard(radius: 28)
        .padding(20)
        .fadeUp()
    }

    // MARK: Conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    bubble(kind: .friend, text: L("As-salamu alaykum! I'm Rafiq, your Muslim friend. Ask me anything about Islam and deen, and I'll do my best, in sha Allah."))

                    ForEach(chat.messages) { message in
                        MessageRow(message: message)
                            .id(message.id)
                    }

                    if chat.isSending {
                        HStack {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Theme.gold))
                                .padding(14)
                                .luxuryCard(radius: 18)
                            Spacer()
                        }
                        .id("typing")
                    }

                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: chat.messages.count) { _ in scrollDown(proxy) }
            .onChange(of: chat.isSending) { _ in scrollDown(proxy) }
        }
        .safeAreaInset(edge: .bottom) { inputBar }
    }

    private func bubble(kind: FriendChat.Message.Kind, text: String) -> some View {
        MessageRow(message: FriendChat.Message(kind: kind, text: text))
    }

    private func scrollDown(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.3)) {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField(L("Ask Rafiq about Islam…"), text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($focused)
                .foregroundColor(Theme.cream)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous), tint: Theme.cardTop.opacity(0.45))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Theme.gold.opacity(0.35), lineWidth: 1)
                )

            Button {
                send()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Theme.onGold)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.goldGradient))
                    .opacity(canSend ? 1 : 0.45)
            }
            .buttonStyle(PressableStyle())
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !chat.isSending
    }

    private func send() {
        let text = draft
        draft = ""
        Haptics.tap()
        Task { await chat.send(text, settings: settings) }
    }
}

struct MessageRow: View {
    let message: FriendChat.Message

    var body: some View {
        switch message.kind {
        case .user:
            HStack {
                Spacer(minLength: 48)
                Text(renderMarkdown(message.text))
                    .foregroundColor(Theme.onGold)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Theme.goldGradient)
                    )
                    .shadow(color: Theme.gold.opacity(0.3), radius: 8, y: 4)
            }
        case .friend:
            HStack {
                Text(renderMarkdown(message.text))
                    .foregroundColor(Theme.cream)
                    .textSelection(.enabled)
                    .padding(14)
                    .luxuryCard(radius: 18)
                Spacer(minLength: 48)
            }
        case .angry:
            HStack {
                AngryFace()
                Spacer()
            }
        case .error:
            HStack {
                Text(message.text)
                    .font(.footnote)
                    .foregroundColor(Theme.cream.opacity(0.85))
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.orange.opacity(0.15))
                    )
                Spacer(minLength: 48)
            }
        }
    }
}

/// Saved conversations. Tap one to continue it, swipe to delete it.
struct ChatListView: View {
    @EnvironmentObject private var chat: FriendChat
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if chat.conversations.isEmpty {
                    Text(L("No saved chats yet"))
                        .foregroundColor(.secondary)
                } else {
                    List {
                        ForEach(chat.conversations) { conversation in
                            Button {
                                chat.open(conversation.id)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(conversation.title)
                                        .lineLimit(2)
                                        .foregroundColor(.primary)
                                    Text(conversation.updated, style: .date)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            chat.delete(offsets.map { chat.conversations[$0].id })
                        }
                    }
                }
            }
            .navigationTitle(L("Chats"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("Done")) { dismiss() }
                }
            }
        }
    }
}
