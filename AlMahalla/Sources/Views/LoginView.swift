import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var email: String = ""
    @State private var isRegisterMode: Bool = false
    @State private var showPassword: Bool = false

    private var tokens: ThemeTokens { ThemeTokens(mode: session.themeMode) }

    var body: some View {
        ZStack {
            BlueGlassWaveBackground(mode: session.themeMode)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    Spacer(minLength: 44)

                    // Branding
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [AlMahallaPalette.blueGlassPrimary, AlMahallaPalette.accentPurple],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 86, height: 86)
                                .shadow(color: AlMahallaPalette.blueGlassPrimary.opacity(0.32), radius: 18, x: 0, y: 10)

                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(.white)
                        }

                        Text("المحلة")
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundColor(tokens.textPrimary)

                        Text(isRegisterMode ? "أنشئ حسابك الجديد على نفس السيرفر" : "دردشة واتصال وغرف بنفس حسابك")
                            .font(.subheadline)
                            .foregroundColor(tokens.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    // Card
                    VStack(spacing: 16) {
                        // Mode Switcher
                        HStack(spacing: 8) {
                            modeButton(title: "تسجيل الدخول", active: !isRegisterMode) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    isRegisterMode = false
                                    session.authError = nil
                                }
                            }
                            modeButton(title: "حساب جديد", active: isRegisterMode) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    isRegisterMode = true
                                    session.authError = nil
                                }
                            }
                        }
                        .padding(4)
                        .background(tokens.inputBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        // Username
                        inputField(
                            icon: "person.fill",
                            placeholder: "اسم المستخدم",
                            text: $username,
                            isSecure: false
                        )

                        if isRegisterMode {
                            inputField(
                                icon: "envelope.fill",
                                placeholder: "البريد الإلكتروني (اختياري)",
                                text: $email,
                                isSecure: false
                            )
                        }

                        // Password
                        HStack(spacing: 10) {
                            Image(systemName: "lock.fill")
                                .foregroundColor(tokens.primary)
                                .frame(width: 22)

                            Group {
                                if showPassword {
                                    TextField("كلمة المرور", text: $password)
                                } else {
                                    SecureField("كلمة المرور", text: $password)
                                }
                            }
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .foregroundColor(tokens.textPrimary)

                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                    .foregroundColor(tokens.textSecondary)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .background(tokens.inputBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(tokens.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        if let err = session.authError {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                Text(err)
                                    .font(.footnote.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                            }
                            .foregroundColor(AlMahallaPalette.errorRed)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                        }

                        Button {
                            Task {
                                if isRegisterMode {
                                    await session.register(
                                        username: username,
                                        password: password,
                                        email: email.isEmpty ? nil : email,
                                        phone: nil
                                    )
                                } else {
                                    await session.login(username: username, password: password)
                                }
                            }
                        } label: {
                            HStack(spacing: 10) {
                                if session.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text(isRegisterMode ? "إنشاء الحساب" : "دخول")
                                        .font(.headline)
                                    Image(systemName: "arrow.left.circle.fill")
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: [AlMahallaPalette.blueGlassPrimary, AlMahallaPalette.accentPurple],
                                    startPoint: .trailing,
                                    endPoint: .leading
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: AlMahallaPalette.blueGlassPrimary.opacity(0.28), radius: 10, x: 0, y: 6)
                        }
                        .disabled(session.isLoading)
                        .padding(.top, 4)
                    }
                    .padding(20)
                    .background(tokens.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(tokens.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: Color.black.opacity(tokens.isDark ? 0.28 : 0.06), radius: 22, x: 0, y: 12)
                    .padding(.horizontal, 20)

                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield.fill")
                            .font(.caption)
                            .foregroundColor(AlMahallaPalette.onlineIndicator)
                        Text("الجلسة محفوظة بأمان داخل iOS Keychain")
                            .font(.caption)
                            .foregroundColor(tokens.textSecondary)
                    }

                    Spacer(minLength: 32)
                }
            }
        }
    }

    private func modeButton(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundColor(active ? .white : tokens.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(active ? tokens.primary : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
    }

    private func inputField(icon: String, placeholder: String, text: Binding<String>, isSecure: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(tokens.primary)
                .frame(width: 22)

            if isSecure {
                SecureField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(tokens.textPrimary)
            } else {
                TextField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(tokens.textPrimary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(tokens.inputBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tokens.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
