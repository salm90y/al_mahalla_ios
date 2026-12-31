import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var showLogoutConfirm = false

    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    var body: some View {
        NavigationStack {
            ZStack {
                BlueGlassWaveBackground(mode: session.themeMode)

                ScrollView {
                    VStack(spacing: 16) {
                        // Profile card
                        if let user = session.currentUser {
                            HStack(spacing: 14) {
                                AvatarCircleView(
                                    name: user.bestName,
                                    avatarURL: user.avatarUrl,
                                    size: 64,
                                    isOnline: true
                                )
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(user.bestName)
                                        .font(.title3.weight(.bold))
                                        .foregroundColor(tokens.textPrimary)
                                    Text("@\(user.username)")
                                        .font(.subheadline)
                                        .foregroundColor(tokens.textSecondary)
                                    if !user.bio.isEmpty {
                                        Text(user.bio)
                                            .font(.caption)
                                            .foregroundColor(tokens.textSecondary)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                            }
                            .padding(18)
                            .background(tokens.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(tokens.border, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }

                        // Theme picker
                        VStack(alignment: .leading, spacing: 12) {
                            Label("مظهر التطبيق", systemImage: "paintpalette.fill")
                                .font(.headline)
                                .foregroundColor(tokens.textPrimary)

                            ForEach(AppThemeMode.allCases) { mode in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        session.themeMode = mode
                                    }
                                } label: {
                                    HStack {
                                        Text(mode.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(tokens.textPrimary)
                                        Spacer()
                                        Image(systemName: session.themeMode == mode ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(session.themeMode == mode ? tokens.primary : tokens.textSecondary)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(session.themeMode == mode ? tokens.primary.opacity(0.12) : tokens.inputBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(18)
                        .background(tokens.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(tokens.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        // Connection info
                        VStack(alignment: .leading, spacing: 10) {
                            Label("حالة الاتصال", systemImage: "server.rack")
                                .font(.headline)
                                .foregroundColor(tokens.textPrimary)

                            HStack {
                                Text("السيرفر")
                                    .foregroundColor(tokens.textSecondary)
                                Spacer()
                                Text("Cloudflare Worker")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundColor(AlMahallaPalette.onlineIndicator)
                            }
                            HStack {
                                Text("حفظ الجلسة")
                                    .foregroundColor(tokens.textSecondary)
                                Spacer()
                                Text("iOS Keychain")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundColor(tokens.primary)
                            }
                            HStack {
                                Text("الإصدار")
                                    .foregroundColor(tokens.textSecondary)
                                Spacer()
                                Text("1.0.0 (المرحلة 1)")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundColor(tokens.textPrimary)
                            }
                        }
                        .font(.subheadline)
                        .padding(18)
                        .background(tokens.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(tokens.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        // Logout
                        Button(role: .destructive) {
                            showLogoutConfirm = true
                        } label: {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("تسجيل الخروج")
                                    .font(.headline)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(AlMahallaPalette.errorRed)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .padding(.top, 6)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("الإعدادات")
            .alert("تسجيل الخروج", isPresented: $showLogoutConfirm) {
                Button("إلغاء", role: .cancel) {}
                Button("خروج", role: .destructive) {
                    session.logout()
                }
            } message: {
                Text("هل تريد تسجيل الخروج وحذف الجلسة من الجهاز؟")
            }
        }
    }
}
