import Foundation
import Combine

// MARK: - Language

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case portuguese = "pt-PT"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:    return "EN 🇬🇧"
        case .portuguese: return "PT 🇵🇹"
        }
    }

    /// BCP-47 locale identifier used for localisation lookups.
    var localeIdentifier: String { rawValue }
}

// MARK: - AppSettings

/// Central store for user-configurable settings, persisted in UserDefaults.
final class AppSettings: ObservableObject {

    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Keys.language) }
    }

    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled) }
    }

    init() {
        let savedLang = UserDefaults.standard.string(forKey: Keys.language)
        language = AppLanguage(rawValue: savedLang ?? "") ?? .english

        // Default: sound ON (object(forKey:) returns nil when key is absent)
        if UserDefaults.standard.object(forKey: Keys.soundEnabled) == nil {
            soundEnabled = true
        } else {
            soundEnabled = UserDefaults.standard.bool(forKey: Keys.soundEnabled)
        }
    }

    // MARK: Localisation helper

    /// Returns a localised string for `key` from the bundle matching the current language.
    func string(_ key: String) -> String {
        let identifier = language.localeIdentifier
        if let path = Bundle.main.path(forResource: identifier, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return NSLocalizedString(key, bundle: bundle, comment: "")
        }
        // Fallback: system localisation
        return NSLocalizedString(key, comment: "")
    }

    // MARK: Private

    private enum Keys {
        static let language     = "appLanguage"
        static let soundEnabled = "soundEnabled"
    }
}
