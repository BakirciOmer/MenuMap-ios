import SwiftUI

// MARK: - Tema Modu
enum AppThemeMode: String, CaseIterable {
    case system
    case light
    case dark

    var displayName: String {
        switch self {
        case .system: return "Sistem"
        case .light: return "Açık"
        case .dark: return "Koyu"
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    // Sistem modunda nil döner -> uygulama telefonun temasını takip eder
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Görünüm Yöneticisi (tek noktadan tema durumu)
final class AppearanceManager: ObservableObject {
    static let shared = AppearanceManager()
    private let storageKey = "@menu_map_theme_mode"

    @Published var mode: AppThemeMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: storageKey) }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: storageKey)
        self.mode = AppThemeMode(rawValue: saved ?? "") ?? .system
    }
}

// MARK: - Tema Seçici (Profil ve Giriş Ekranında Kullanılır)
struct ThemeModePicker: View {
    @ObservedObject private var appearance = AppearanceManager.shared

    var body: some View {
        Picker("Görünüm", selection: $appearance.mode) {
            ForEach(AppThemeMode.allCases, id: \.self) { theme in
                Label(theme.displayName, systemImage: theme.iconName)
                    .tag(theme)
            }
        }
        .pickerStyle(.segmented)
    }
}
