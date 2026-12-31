import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var session: SessionStore
    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    var body: some View {
        TabView {
            ChatListView()
                .tabItem {
                    Label("الدردشات", systemImage: "bubble.left.and.bubble.right.fill")
                }

            FriendsView()
                .tabItem {
                    Label("الأصدقاء", systemImage: "person.2.fill")
                }

            SettingsView()
                .tabItem {
                    Label("الإعدادات", systemImage: "gearshape.fill")
                }
        }
        .tint(tokens.primary)
    }
}
