import SwiftUI

struct FriendsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var friends: [FriendItem] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?

    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    var body: some View {
        NavigationStack {
            ZStack {
                BlueGlassWaveBackground(mode: session.themeMode)

                if let errorMessage, friends.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.2.slash")
                            .font(.system(size: 40))
                            .foregroundColor(AlMahallaPalette.errorRed)
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundColor(tokens.textSecondary)
                        Button("إعادة المحاولة") {
                            Task { await loadFriends() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(tokens.primary)
                    }
                    .padding()
                } else if isLoading && friends.isEmpty {
                    ProgressView("جاري تحميل الأصدقاء...")
                        .foregroundColor(tokens.textSecondary)
                } else if friends.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 44))
                            .foregroundColor(tokens.primary.opacity(0.6))
                        Text("لا يوجد أصدقاء حالياً")
                            .font(.headline)
                            .foregroundColor(tokens.textPrimary)
                    }
                } else {
                    List {
                        ForEach(friends) { friend in
                            NavigationLink {
                                ChatDetailView(
                                    otherUserId: friend.id,
                                    otherName: friend.bestName,
                                    otherUsername: friend.username,
                                    otherAvatar: friend.avatarUrl,
                                    isOnline: friend.isOnline
                                )
                            } label: {
                                HStack(spacing: 12) {
                                    AvatarCircleView(
                                        name: friend.bestName,
                                        avatarURL: friend.avatarUrl,
                                        size: 48,
                                        isOnline: friend.isOnline
                                    )
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(friend.bestName)
                                            .font(.body.weight(.semibold))
                                            .foregroundColor(tokens.textPrimary)
                                        Text(friend.isOnline ? "متصل الآن" : "@\(friend.username)")
                                            .font(.caption)
                                            .foregroundColor(friend.isOnline ? AlMahallaPalette.onlineIndicator : tokens.textSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(tokens.border.opacity(0.6))
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .refreshable {
                        await loadFriends()
                    }
                }
            }
            .navigationTitle("الأصدقاء")
            .task {
                await loadFriends()
            }
        }
    }

    private func loadFriends() async {
        guard let token = session.token, let user = session.currentUser else { return }
        if friends.isEmpty { isLoading = true }
        errorMessage = nil
        do {
            friends = try await AlMahallaAPIClient.shared.fetchFriends(token: token, user: user)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
