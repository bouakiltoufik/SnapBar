import AppKit

/// Moteur d'IA utilisé par les actions intelligentes.
enum AIProvider: String, CaseIterable, Identifiable {
    case local
    case claude

    var id: String { rawValue }

    var title: String {
        switch self {
        case .local: String(localized: "Modèle local")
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

/// Moteurs de recherche proposés (*** = texte recherché).
enum SearchEngine: String, CaseIterable, Identifiable {
    case google, duckduckgo, bing, brave, ecosia, startpage, kagi, custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .google: "Google"
        case .duckduckgo: "DuckDuckGo"
        case .bing: "Bing"
        case .brave: "Brave"
        case .ecosia: "Ecosia"
        case .startpage: "Startpage"
        case .kagi: "Kagi"
        case .custom: String(localized: "Personnalisé…")
        }
    }

    var template: String {
        switch self {
        case .google: "https://www.google.com/search?q=***"
        case .duckduckgo: "https://duckduckgo.com/?q=***"
        case .bing: "https://www.bing.com/search?q=***"
        case .brave: "https://search.brave.com/search?q=***"
        case .ecosia: "https://www.ecosia.org/search?q=***"
        case .startpage: "https://www.startpage.com/do/search?q=***"
        case .kagi: "https://kagi.com/search?q=***"
        case .custom: Prefs.string(Prefs.customSearchURL, default: SearchEngine.google.template)
        }
    }

    static func url(for query: String) -> URL? {
        let engine = SearchEngine(rawValue: Prefs.string(Prefs.searchEngine, default: "google")) ?? .google
        return URL(string: engine.template.replacingOccurrences(of: "***", with: query.urlQueryEncoded))
    }
}

extension String {
    /// Encodage strict pour un paramètre d'URL.
    var urlQueryEncoded: String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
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
    static let warmUpModel = "warmUpModel"
    static let claudeModel = "claudeModel"
    static let searchEngine = "searchEngine"
    static let customSearchURL = "customSearchURL"
    static let excludedApps = "excludedApps"
    static let hotkeyEnabled = "hotkeyEnabled"
    static let hotkeyKeyCode = "hotkeyKeyCode"
    static let hotkeyModifiers = "hotkeyModifiers"
    static let hotkeyDisplay = "hotkeyDisplay"
    static let longPressPaste = "longPressPaste"
    static let composeEnabled = "composeEnabled"
    static let composeKeyCode = "composeKeyCode"
    static let composeModifiers = "composeModifiers"
    static let composeDisplay = "composeDisplay"
    static let composeMode = "composeMode"
    static let composeUseSelection = "composeUseSelection"
    static let composeHistory = "composeHistory"
    /// Historique des résultats de l'IA (fenêtre « Écrire » → Historique).
    static let resultHistoryEnabled = "resultHistoryEnabled"
    static let captureEnabled = "captureEnabled"
    static let captureKeyCode = "captureKeyCode"
    static let captureModifiers = "captureModifiers"
    static let captureDisplay = "captureDisplay"
    static let remoteInsert = "remoteInsert"
    static let barSize = "barSize"
    static let menuBarIcon = "menuBarIcon"
    static let theme = "theme"
    static let position = "position"

    static let defaultLocalBaseURL = "http://127.0.0.1:8080/v1"
    static let defaultLocalModel = "qwen4-35b"
    static let defaultClaudeModel = "claude-opus-5-5"
    /// ⌃⌘P par défaut.
    static let defaultHotkeyKeyCode = 35
    static let defaultHotkeyModifiers = Int(NSEvent.ModifierFlags([.control, .command]).rawValue)
    /// ⌃⌘E par défaut pour la fenêtre « Écrire ».
    static let defaultComposeKeyCode = 14
    /// ⌃⌘T par défaut pour « Capturer le texte ».
    static let defaultCaptureKeyCode = 17

    /// Bureaux à distance (Windows App…) : on y colle avec ⌃V, ou on tape le texte.
    static let remoteApps: Set<String> = [
        "com.microsoft.rdc.macos", "com.microsoft.rdc.mac", "com.microsoft.rdc.osx.beta",
        "com.citrix.receiver.icaviewer.mac", "com.vmware.horizon", "com.p5sys.jump.mac.viewer",
        "com.parallels.client",
    ]
    static var typeInRemoteApps: Bool { string(remoteInsert, default: "paste") == "type" }

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            enabled: true,
            copyFallback: true,
            translateTarget: "fr",
            provider: AIProvider.local.rawValue,
            localBaseURL: defaultLocalBaseURL,
            localModel: defaultLocalModel,
            claudeModel: defaultClaudeModel,
            searchEngine: SearchEngine.google.rawValue,
            hotkeyEnabled: true,
            hotkeyKeyCode: defaultHotkeyKeyCode,
            hotkeyModifiers: defaultHotkeyModifiers,
            hotkeyDisplay: "P",
            longPressPaste: true,
            composeEnabled: true,
            warmUpModel: true,
            composeKeyCode: defaultComposeKeyCode,
            composeModifiers: defaultHotkeyModifiers,
            composeDisplay: "E",
            composeMode: "write",
            composeUseSelection: true,
            resultHistoryEnabled: true,
            captureEnabled: true,
            captureKeyCode: defaultCaptureKeyCode,
            captureModifiers: defaultHotkeyModifiers,
            captureDisplay: "T",
            remoteInsert: "paste",
            barSize: "medium",
            theme: "dark",
            position: "above",
        ])
    }

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabled) }
    static var useCopyFallback: Bool { UserDefaults.standard.bool(forKey: copyFallback) }
    static var useLongPressPaste: Bool { UserDefaults.standard.bool(forKey: longPressPaste) }
    static var currentTranslateTarget: String { string(translateTarget, default: "fr") }
    static var barBelow: Bool { string(position, default: "above") == "below" }

    static var excluded: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: excludedApps) ?? [])
    }

    static var currentProvider: AIProvider {
        AIProvider(rawValue: string(provider, default: "")) ?? .local
    }

    static var currentLocalBaseURL: String { string(localBaseURL, default: defaultLocalBaseURL) }
    static var currentLocalModel: String { string(localModel, default: defaultLocalModel) }
    static var currentClaudeModel: String { string(claudeModel, default: defaultClaudeModel) }

    static func string(_ key: String, default fallback: String) -> String {
        let value = UserDefaults.standard.string(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? fallback : value
    }
}

/// Langues proposées pour la traduction.
enum Languages {
    static let all: [(code: String, name: String)] = [
        ("fr", String(localized: "Français")), ("en", String(localized: "Anglais")), ("ar", String(localized: "Arabe")), (
            "es",
            String(localized: "Espagnol")
        ),
        ("de", String(localized: "Allemand")), ("it", String(localized: "Italien")), ("pt", String(localized: "Portugais")), (
            "zh",
            String(localized: "Chinois")
        ),
    ]

    static func name(_ code: String) -> String {
        all.first { $0.code == code }?.name ?? code
    }
}
