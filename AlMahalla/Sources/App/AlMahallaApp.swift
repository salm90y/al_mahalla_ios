import SwiftUI

@main
struct AlMahallaApp: App {
    @StateObject private var session = SessionStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if session.isAuthenticated {
                    MainTabView()
                } else {
                    LoginView()
                }
            }
            .environmentObject(session)
            .environment(\.layoutDirection, .rightToLeft)
            .preferredColorScheme(colorScheme(for: session.themeMode))
        }
    }

    private func colorScheme(for mode: AppThemeMode) -> ColorScheme? {
        switch mode {
        case .dark: return .dark
        case .light, .blueGlass: return .light
        }
    }
}
