import SwiftUI

struct ChatListView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var conversations: [ConversationItem] = []
    @State private var searchText: String = ""
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?

    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    private var filteredConversations: [ConversationItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return conversations }
        return conversations.filter {
            $0.otherName.localizedCaseInsensitiveContains(q) ||
            $0.otherUsername.localizedCaseInsensitiveContains(q) ||
            $0.lastMessageText.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                BlueGlassWaveBackground(mode: session.themeMode)

                VStack(spacing: 0) {
                    // Search bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(tokens.textSecondary)
                        TextField("ابحث في الدردشات...", text: $searchText)
                            .foregroundColor(tokens.textPrimary)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(tokens.textSecondary)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(tokens.inputBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(tokens.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    if let errorMessage, conversations.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.system(size: 40))
                                .foregroundColor(AlMahallaPalette.errorRed)
                            Text(errorMessage)
                                .font(.subheadline)
                                .foregroundColor(tokens.textSecondary)
                                .multilineTextAlignment(.center)
                            Button("إعادة المحاولة") {
                                Task { await loadConversations() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(tokens.primary)
                        }
                        .padding()
                        Spacer()
                    } else if isLoading && conversations.isEmpty {
                        Spacer()
                        ProgressView("جاري تحميل الدردشات...")
                            .foregroundColor(tokens.textSecondary)
                        Spacer()
                    } else if filteredConversations.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "bubble.left.and.text.bubble.right")
                                .font(.system(size: 44))
                                .foregroundColor(tokens.primary.opacity(0.6))
                            Text("لا توجد محادثات بعد")
                                .font(.headline)
                                .foregroundColor(tokens.textPrimary)
                            Text("افتح تبويب الأصدقاء لبدء محادثة جديدة")
                                .font(.subheadline)
                                .foregroundColor(tokens.textSecondary)
                        }
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredConversations) { item in
                                NavigationLink {
                                    ChatDetailView(
                                        otherUserId: item.otherUserId,
                                        otherName: item.otherName,
                                        otherUsername: item.otherUsername,
                                        otherAvatar: item.otherAvatar,
                                        isOnline: item.isOnline
                                    )
                                } label: {
                                    conversationRow(item)
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparatorTint(tokens.border.opacity(0.6))
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .refreshable {
                            await loadConversations()
                        }
                    }
                }
            }
            .navigationTitle("الدردشات")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task { await loadConversations() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(tokens.primary)
                    }
                }
            }
            .task {
                await loadConversations()
            }
        }
    }

    private func conversationRow(_ item: ConversationItem) -> some View {
        HStack(spacing: 12) {
            AvatarCircleView(
                name: item.otherName,
                avatarURL: item.otherAvatar,
                size: 52,
                isOnline: item.isOnline
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.otherName)
                        .font(.body.weight(.bold))
                        .foregroundColor(tokens.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text(TimestampFormatter.shortTime(fromMs: item.lastMessageAt))
                        .font(.caption)
                        .foregroundColor(tokens.textSecondary)
                }

                HStack {
                    Text(item.lastMessageText.isEmpty ? "ابدأ المحادثة..." : item.lastMessageText)
                        .font(.subheadline)
                        .foregroundColor(item.unreadCount > 0 ? tokens.textPrimary : tokens.textSecondary)
                        .fontWeight(item.unreadCount > 0 ? .semibold : .regular)
                        .lineLimit(1)
                    Spacer()
                    if item.unreadCount > 0 {
                        Text("\(item.unreadCount)")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(tokens.primary)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func loadConversations() async {
        guard let token = session.token, let user = session.currentUser else { return }
        if conversations.isEmpty { isLoading = true }
        errorMessage = nil
        do {
            conversations = try await AlMahallaAPIClient.shared.fetchConversations(token: token, user: user)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
