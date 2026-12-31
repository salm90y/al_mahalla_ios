import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Color tokens mirrored directly from Android's `Theme.kt` and `colors.xml`.
enum AlMahallaPalette {
    // BlueGlass tokens
    static let blueGlassPrimary = Color(hex: 0x0878F9)
    static let blueGlassLight = Color(hex: 0x5FB8FF)
    static let blueGlassDark = Color(hex: 0x0A4DC2)
    static let blueGlassBg = Color(hex: 0xF6FAFF)
    static let blueGlassSurfaceSoft = Color(hex: 0xEDF5FF)
    static let blueGlassBorder = Color(hex: 0xCDE2FD)
    static let blueGlassTextPrimary = Color(hex: 0x101B35)
    static let blueGlassTextSecondary = Color(hex: 0x58749C)

    // Classic / Header tokens
    static let primaryBlue = Color(hex: 0x2563EB)
    static let headerGradientStart = Color(hex: 0x1C2A52)
    static let headerGradientEnd = Color(hex: 0x3B2B78)
    static let accentPurple = Color(hex: 0x6C5CE7)
    static let edgeCyan = Color(hex: 0x00D2D3)
    static let onlineIndicator = Color(hex: 0x10B981)
    static let errorRed = Color(hex: 0xEE5253)

    // Dark theme tokens
    static let darkBg = Color(hex: 0x0F172A)
    static let darkSurface = Color(hex: 0x1E293B)
    static let darkSurfaceVariant = Color(hex: 0x28334E)
    static let darkTextPrimary = Color(hex: 0xF8FAFC)
    static let darkTextSecondary = Color(hex: 0x94A3B8)
    static let darkBorder = Color(hex: 0x334155)

    // Light neutral tokens
    static let lightBg = Color(hex: 0xFFFFFF)
    static let lightPillBg = Color(hex: 0xF1F5F9)
    static let lightBorder = Color(hex: 0xE2E8F0)
    static let lightTextPrimary = Color(hex: 0x0F172A)
    static let lightTextSecondary = Color(hex: 0x64748B)
}

enum AppThemeMode: String, CaseIterable, Identifiable {
    case blueGlass
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blueGlass: return "الأزرق الزجاجي"
        case .dark: return "داكن مريح"
        case .light: return "فاتح كلاسيكي"
        }
    }
}

struct ThemeTokens {
    let mode: AppThemeMode

    var isDark: Bool { mode == .dark }
    var isBlueGlass: Bool { mode == .blueGlass }

    var primary: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassPrimary
        case .dark: return Color(hex: 0x3B82F6)
        case .light: return AlMahallaPalette.primaryBlue
        }
    }

    var background: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassBg
        case .dark: return AlMahallaPalette.darkBg
        case .light: return AlMahallaPalette.lightBg
        }
    }

    var surface: Color {
        switch mode {
        case .blueGlass: return Color.white.opacity(0.92)
        case .dark: return AlMahallaPalette.darkSurface
        case .light: return Color.white
        }
    }

    var inputBackground: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassSurfaceSoft
        case .dark: return AlMahallaPalette.darkSurfaceVariant
        case .light: return AlMahallaPalette.lightPillBg
        }
    }

    var border: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassBorder
        case .dark: return AlMahallaPalette.darkBorder
        case .light: return AlMahallaPalette.lightBorder
        }
    }

    var textPrimary: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassTextPrimary
        case .dark: return AlMahallaPalette.darkTextPrimary
        case .light: return AlMahallaPalette.lightTextPrimary
        }
    }

    var textSecondary: Color {
        switch mode {
        case .blueGlass: return AlMahallaPalette.blueGlassTextSecondary
        case .dark: return AlMahallaPalette.darkTextSecondary
        case .light: return AlMahallaPalette.lightTextSecondary
        }
    }
}

struct BlueGlassWaveBackground: View {
    let mode: AppThemeMode

    var body: some View {
        ZStack {
            ThemeTokens(mode: mode).background.ignoresSafeArea()

            if mode == .blueGlass {
                LinearGradient(
                    colors: [
                        AlMahallaPalette.blueGlassPrimary.opacity(0.14),
                        AlMahallaPalette.blueGlassLight.opacity(0.08),
                        Color.clear
                    ],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                )
                .ignoresSafeArea()

                Circle()
                    .fill(AlMahallaPalette.blueGlassLight.opacity(0.22))
                    .frame(width: 280, height: 280)
                    .blur(radius: 50)
                    .offset(x: -110, y: -260)

                Circle()
                    .fill(AlMahallaPalette.blueGlassPrimary.opacity(0.14))
                    .frame(width: 260, height: 260)
                    .blur(radius: 60)
                    .offset(x: 130, y: 280)
            } else if mode == .dark {
                LinearGradient(
                    colors: [
                        AlMahallaPalette.headerGradientStart.opacity(0.45),
                        AlMahallaPalette.darkBg
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }
        }
    }
}

struct AvatarCircleView: View {
    let name: String
    let avatarURL: String
    var size: CGFloat = 48
    var isOnline: Bool = false

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "م" : String(trimmed.prefix(1))
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let url = URL(string: avatarURL), avatarURL.hasPrefix("http") {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            placeholderCircle
                        }
                    }
                } else {
                    placeholderCircle
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())

            if isOnline {
                Circle()
                    .fill(AlMahallaPalette.onlineIndicator)
                    .frame(width: size * 0.28, height: size * 0.28)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
            }
        }
    }

    private var placeholderCircle: some View {
        LinearGradient(
            colors: [AlMahallaPalette.blueGlassPrimary, AlMahallaPalette.accentPurple],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            Text(initial)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundColor(.white)
        )
    }
}
