import SwiftUI

struct ChatDetailView: View {
    @EnvironmentObject private var session: SessionStore
    let otherUserId: String
    let otherName: String
    let otherUsername: String
    let otherAvatar: String
    let isOnline: Bool

    @State private var messages: [ChatMessageItem] = []
    @State private var draftText: String = ""
    @State private var isLoading: Bool = false
    @State private var isSending: Bool = false
    @State private var errorMessage: String?

    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    var body: some View {
        ZStack {
            BlueGlassWaveBackground(mode: session.themeMode)

            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            if isLoading && messages.isEmpty {
                                ProgressView("جاري تحميل الرسائل...")
                                    .padding(.top, 40)
                            } else if messages.isEmpty {
                                Text("لا توجد رسائل بعد. أرسل أول رسالة!")
                                    .font(.subheadline)
                                    .foregroundColor(tokens.textSecondary)
                                    .padding(.top, 48)
                            } else {
                                ForEach(messages) { msg in
                                    messageBubble(msg)
                                        .id(msg.id)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                    }
                    .onChange(of: messages.count) { _ in
                        if let lastId = messages.last?.id {
                            withAnimation(.easeOut(duration: 0.2)) {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(AlMahallaPalette.errorRed)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                }

                // Composer
                HStack(spacing: 10) {
                    TextField("اكتب رسالة...", text: $draftText, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .foregroundColor(tokens.textPrimary)
                        .background(tokens.inputBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(tokens.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Button {
                        Task { await sendCurrentMessage() }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [AlMahallaPalette.blueGlassPrimary, AlMahallaPalette.accentPurple],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 44, height: 44)
                            if isSending {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "paperplane.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .disabled(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(tokens.surface.ignoresSafeArea(edges: .bottom))
                .overlay(alignment: .top) {
                    Divider().background(tokens.border)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    AvatarCircleView(name: otherName, avatarURL: otherAvatar, size: 34, isOnline: isOnline)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(otherName)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(tokens.textPrimary)
                        Text(isOnline ? "متصل الآن" : "غير متصل")
                            .font(.caption2)
                            .foregroundColor(isOnline ? AlMahallaPalette.onlineIndicator : tokens.textSecondary)
                    }
                }
            }
        }
        .task {
            await loadMessages()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                guard !Task.isCancelled else { break }
                await loadMessages(silent: true)
            }
        }
    }

    private func messageBubble(_ msg: ChatMessageItem) -> some View {
        HStack {
            if msg.isOutgoing { Spacer(minLength: 48) }

            VStack(alignment: msg.isOutgoing ? .trailing : .leading, spacing: 4) {
                Text(displayText(for: msg))
                    .font(.body)
                    .foregroundColor(msg.isOutgoing ? .white : tokens.textPrimary)

                Text(TimestampFormatter.shortTime(fromMs: msg.createdAt))
                    .font(.caption2)
                    .foregroundColor(msg.isOutgoing ? Color.white.opacity(0.75) : tokens.textSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Group {
                    if msg.isOutgoing {
                        LinearGradient(
                            colors: [AlMahallaPalette.blueGlassPrimary, AlMahallaPalette.accentPurple],
                            startPoint: .topTrailing,
                            endPoint: .bottomLeading
                        )
                    } else {
                        tokens.surface
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(msg.isOutgoing ? Color.clear : tokens.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            if !msg.isOutgoing { Spacer(minLength: 48) }
        }
    }

    private func displayText(for msg: ChatMessageItem) -> String {
        if !msg.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return msg.content
        }
        switch msg.type.lowercased() {
        case "image": return "📷 صورة"
        case "audio", "voice": return "🎤 رسالة صوتية"
        case "video": return "🎥 فيديو"
        case "file": return "📎 \(msg.fileName.isEmpty ? "ملف" : msg.fileName)"
        default: return msg.content
        }
    }

    private func loadMessages(silent: Bool = false) async {
        guard let token = session.token, let user = session.currentUser else { return }
        if !silent { isLoading = true }
        do {
            let fetched = try await AlMahallaAPIClient.shared.fetchMessages(
                token: token,
                user: user,
                otherUserId: otherUserId,
                otherUsername: otherUsername
            )
            messages = fetched
            errorMessage = nil
        } catch {
            if !silent { errorMessage = error.localizedDescription }
        }
        if !silent { isLoading = false }
    }

    private func sendCurrentMessage() async {
        guard let token = session.token, let user = session.currentUser else { return }
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draftText = ""
        isSending = true
        errorMessage = nil
        do {
            let sent = try await AlMahallaAPIClient.shared.sendMessage(
                token: token,
                user: user,
                otherUserId: otherUserId,
                text: text
            )
            messages.append(sent)
        } catch {
            draftText = text
            errorMessage = error.localizedDescription
        }
        isSending = false
    }
}
