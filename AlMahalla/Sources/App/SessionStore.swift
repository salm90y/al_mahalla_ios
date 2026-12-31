import Foundation
import SwiftUI

@MainActor
final class SessionStore: ObservableObject {
    @Published var token: String?
    @Published var currentUser: UserProfile?
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var authError: String?
    @Published var themeMode: AppThemeMode = .blueGlass {
        didSet {
            UserDefaults.standard.set(themeMode.rawValue, forKey: Self.themeKey)
        }
    }

    private static let userCacheKey = "almahalla_cached_user_v1"
    private static let themeKey = "almahalla_theme_mode_v1"

    init() {
        if let rawTheme = UserDefaults.standard.string(forKey: Self.themeKey),
           let savedTheme = AppThemeMode(rawValue: rawTheme) {
            self.themeMode = savedTheme
        }

        if let savedToken = KeychainStore.loadToken(),
           let userData = UserDefaults.standard.data(forKey: Self.userCacheKey),
           let cachedUser = try? JSONDecoder().decode(UserProfile.self, from: userData) {
            self.token = savedToken
            self.currentUser = cachedUser
            self.isAuthenticated = true
            Task { await refreshProfile() }
        }
    }

    func login(username: String, password: String) async {
        authError = nil
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPass = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanUser.count >= 3 else {
            authError = "اسم المستخدم يجب أن يتكون من 3 أحرف على الأقل"
            return
        }
        guard cleanPass.count >= 4 else {
            authError = "كلمة المرور يجب أن تتكون من 4 أحرف على الأقل"
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await AlMahallaAPIClient.shared.login(username: cleanUser, password: cleanPass)
            persistSession(token: result.token, user: result.user)
        } catch {
            authError = error.localizedDescription
        }
    }

    func register(username: String, password: String, email: String?, phone: String?) async {
        authError = nil
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPass = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanUser.count >= 3 else {
            authError = "اسم المستخدم يجب أن يتكون من 3 أحرف على الأقل"
            return
        }
        guard cleanPass.count >= 4 else {
            authError = "كلمة المرور يجب أن تتكون من 4 أحرف على الأقل"
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await AlMahallaAPIClient.shared.register(
                username: cleanUser,
                password: cleanPass,
                email: email,
                phone: phone
            )
            persistSession(token: result.token, user: result.user)
        } catch {
            authError = error.localizedDescription
        }
    }

    func refreshProfile() async {
        guard let token else { return }
        if let updated = try? await AlMahallaAPIClient.shared.fetchMe(token: token) {
            persistSession(token: token, user: updated)
        }
    }

    func logout() {
        KeychainStore.deleteToken()
        UserDefaults.standard.removeObject(forKey: Self.userCacheKey)
        token = nil
        currentUser = nil
        isAuthenticated = false
        authError = nil
    }

    private func persistSession(token: String, user: UserProfile) {
        KeychainStore.saveToken(token)
        if let encoded = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(encoded, forKey: Self.userCacheKey)
        }
        self.token = token
        self.currentUser = user
        self.isAuthenticated = true
    }
}
