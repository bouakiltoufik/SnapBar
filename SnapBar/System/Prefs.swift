import Foundation

/// Moteur d'IA utilisé par les actions intelligentes.
enum AIProvider: String, CaseIterable, Identifiable {
    case local
    case claude

    var id: String { rawValue }

    var title: String {
        switch self {
        case .local: "Modèle local"
        case .claude: "Claude"
        }
    }

    /// Nom du compte dans le trousseau pour la clé API de ce moteur.
    var keychainAccount: String {
        switch self {
        case .local: "local-api-key"
        case .claude: "anthropic-api-key"
        }
    }
}

/// Clés des réglages (UserDefaults) et valeurs par défaut.
enum Prefs {
    static let enabled = "enabled"
    static let copyFallback = "copyFallback"
    static let translateTarget = "translateTarget"
    static let provider = "provider"
    static let localBaseURL = "localBaseURL"
    static let localModel = "localModel"
    static let claudeModel = "claudeModel"

    static let defaultLocalBaseURL = "http://127.0.0.1:8080/v1"
    static let defaultLocalModel = "qwen4-35b"
    static let defaultClaudeModel = "claude-opus-5-5"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            enabled: true,
            copyFallback: true,
            translateTarget: "fr",
            provider: AIProvider.local.rawValue,
            localBaseURL: defaultLocalBaseURL,
            localModel: defaultLocalModel,
            claudeModel: defaultClaudeModel,
        ])
    }

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabled) }
    static var useCopyFallback: Bool { UserDefaults.standard.bool(forKey: copyFallback) }
    static var currentTranslateTarget: String { string(translateTarget, default: "fr") }

    static var currentProvider: AIProvider {
        AIProvider(rawValue: string(provider, default: "")) ?? .local
    }

    static var currentLocalBaseURL: String { string(localBaseURL, default: defaultLocalBaseURL) }
    static var currentLocalModel: String { string(localModel, default: defaultLocalModel) }
    static var currentClaudeModel: String { string(claudeModel, default: defaultClaudeModel) }

    private static func string(_ key: String, default fallback: String) -> String {
        let value = UserDefaults.standard.string(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? fallback : value
    }
}
