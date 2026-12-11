import AppKit
import Carbon.HIToolbox
import CoreServices
import SwiftUI

/// En-tête affiché pendant un chargement ou sur une carte de résultat.
struct BarHeader {
    let title: String
    let icon: String
    let tint: Color
}

/// Un bouton de la barre principale.
struct BarItem: Identifiable {
    let id: String
    let icon: String
    let title: String
    var tint: Color?
    var gradient = false
    var separatorBefore = false
    let perform: () -> Void
}

/// Ce qu'on détecte dans la sélection (calculé une fois, à l'ouverture de la barre).
struct SelectionContext {
    var links: [URL] = []
    var email: String?
    var definition: String?
    var fileURL: URL?
    var pasteboardHasText = false

    init() {}

    init(text: String) {
        pasteboardHasText = !(NSPasteboard.general.string(forType: .string) ?? "").isEmpty
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 5000 else { return }

        // Liens et adresse e-mail.
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let matches = detector.matches(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed))
            for match in matches {
                guard let url = match.url, let scheme = url.scheme?.lowercased() else { continue }
                if scheme == "mailto" {
                    if matches.count == 1 { email = url.absoluteString.replacingOccurrences(of: "mailto:", with: "") }
                } else if scheme == "http" || scheme == "https" {
                    links.append(url)
                }
            }
        }

        // Chemin de fichier ou de dossier.
        if trimmed.hasPrefix("/") || trimmed.hasPrefix("~"), !trimmed.contains("\n") {
            let path = (trimmed as NSString).expandingTildeInPath
            if FileManager.default.fileExists(atPath: path) { fileURL = URL(fileURLWithPath: path) }
        }

        // Mot présent dans le dictionnaire de macOS.
        if trimmed.count <= 40, trimmed.allSatisfy({ $0.isLetter || $0 == "-" || $0 == "'" || $0 == "’" }) {
            let range = CFRange(location: 0, length: (trimmed as NSString).length)
            definition = DCSCopyTextDefinition(nil, trimmed as CFString, range)?.takeRetainedValue() as String?
        }
    }
}

/// État et actions de la barre flottante.
@Observable
final class BarModel {
    enum Mode {
        case actions
        case ai
        case loading(BarHeader)
        case result(BarHeader, text: String, canReplace: Bool)
        case message(String)
        case error(String)

        /// Identifiant stable par écran, pour animer les transitions.
        var key: String {
            switch self {
            case .actions: "actions"
            case .ai: "ai"
            case .loading: "loading"
            case .result: "result"
            case .message: "message"
            case .error: "error"
            }
        }
    }

    private(set) var mode: Mode = .actions
    private(set) var selection = Selection(text: "", editability: .unknown)
    private(set) var context = SelectionContext()
    var justCopied = false
    /// Bouton surligné au clavier (nil = utilisation à la souris).
    var keyboardIndex: Int?
    var aiIndex = 0

    /// Fournis par PanelController.
    @ObservationIgnored var hideAnimated: () -> Void = {}
    @ObservationIgnored var hideNow: () -> Void = {}
    @ObservationIgnored var releaseKeyboard: () -> Void = {}
    @ObservationIgnored private var task: Task<Void, Never>?

    private let store = ActionStore.shared

    func reset(with selection: Selection, keyboard: Bool) {
        cancel()
        self.selection = selection
        context = SelectionContext(text: selection.text)
        justCopied = false
        mode = .actions
        keyboardIndex = keyboard ? 0 : nil
        aiIndex = 0
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    /// Ouvre « Répondre » dans la fenêtre « Écrire » avec le message sélectionné.
    @ObservationIgnored var onReply: ((String) -> Void)?
    /// Bouton « Écrire » : ouvre la sélection dans la fenêtre de rédaction.
    @ObservationIgnored var onCompose: ((String) -> Void)?

    /// Vrai pendant que la réponse de l'IA arrive (boutons de la carte en attente).
    var isStreaming = false

    func setMode(_ newMode: Mode) {
        withAnimation(.snappy(duration: 0.2)) { mode = newMode }
    }

    var keyboardActive: Bool { keyboardIndex != nil }
    var trimmedText: String { selection.text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasSelection: Bool { !trimmedText.isEmpty }

    var providerName: String {
        switch Prefs.currentProvider {
        case .local: Prefs.currentLocalModel
        case .claude: "Claude"
        }
    }

    // MARK: - Boutons visibles

    /// Les boutons à afficher, dans l'ordre choisi, seulement quand ils ont du sens.
    var barItems: [BarItem] {
        var items: [BarItem] = []
        for entry in store.bar where entry.enabled {
            let id = entry.id
            func add(_ title: String? = nil, _ action: @escaping (BarModel) -> Void) {
                items.append(BarItem(id: id.rawValue, icon: id.icon, title: title ?? id.title, tint: id.tint) { [weak self] in
                    if let self { action(self) }
                })
            }
            switch id {
            case .copy where hasSelection: add { $0.copy() }
            case .cut where hasSelection && selection.isEditable: add { $0.cut() }
            case .paste where context.pasteboardHasText && selection.mayBeEditable: add { $0.paste() }
            case .openLinks where !context.links.isEmpty:
                add(context.links.count > 1 ? String(localized: "Ouvrir (\(context.links.count))") : nil) { $0.openLinks() }
            case .email where context.email != nil: add { $0.writeEmail() }
            case .define where context.definition != nil: add { $0.define() }
            case .reveal where context.fileURL != nil: add { $0.reveal() }
            case .search where hasSelection && trimmedText.count <= 1000: add { $0.search() }
            case .translate where hasSelection: add { $0.translate() }
            case .spelling where hasSelection: add { $0.spellCheck() }
            case .compose where hasSelection && onCompose != nil:
                items.append(BarItem(
                    id: id.rawValue, icon: id.icon, title: id.title, tint: id.tint, separatorBefore: true
                ) { [weak self] in self?.openInCompose() })
            case .ai where hasSelection:
                let pinned = aiItems.filter(\.pinned)
                for (index, item) in pinned.enumerated() {
                    items.append(BarItem(
                        id: item.id, icon: item.icon, title: item.title, tint: item.color,
                        separatorBefore: index == 0
                    ) { [weak self] in self?.run(item) })
                }
                items.append(BarItem(
                    id: "ai", icon: "sparkles", title: String(localized: "IA"), gradient: true, separatorBefore: pinned.isEmpty
                ) { [weak self] in self?.showAI() })
            default:
                break
            }
        }
        return items
    }

    var aiItems: [AIItem] { store.ai.filter(\.enabled) }

    // MARK: - Clavier

    /// Traite une touche quand la barre est pilotée au clavier. Retourne faux si la touche n'est pas pour nous.
    func handleKey(_ event: NSEvent) -> Bool {
        let code = Int(event.keyCode)
        let isReturn = code == kVK_Return || code == kVK_ANSI_KeypadEnter
        switch mode {
        case .actions:
            let items = barItems
            guard !items.isEmpty else { return false }
            let current = keyboardIndex ?? 0
            switch code {
            case kVK_LeftArrow: keyboardIndex = (current - 1 + items.count) % items.count
            case kVK_RightArrow, kVK_Tab: keyboardIndex = (current + 1) % items.count
            case kVK_Escape: hideAnimated()
            case _ where isReturn || code == kVK_Space: items[min(current, items.count - 1)].perform()
            default: return false
            }
        case .ai:
            let items = aiItems
            switch code {
            case kVK_LeftArrow: aiIndex = max(aiIndex - 1, 0)
            case kVK_RightArrow, kVK_Tab: aiIndex = min(aiIndex + 1, items.count - 1)
            case kVK_UpArrow: if aiIndex >= 2 { aiIndex -= 2 } else { backToActions() }
            case kVK_DownArrow: aiIndex = min(aiIndex + 2, items.count - 1)
            case kVK_Escape: backToActions()
            case _ where isReturn || code == kVK_Space: if items.indices.contains(aiIndex) { run(items[aiIndex]) }
            default: return false
            }
        case let .result(_, text, canReplace):
            if isStreaming {
                guard code == kVK_Escape else { return true }
                close()
            } else if isReturn, canReplace {
                replaceSelection(with: text)
            } else if isReturn {
                copyResult(text)
            } else if code == kVK_ANSI_C, event.modifierFlags.contains(.command) {
                copyResult(text)
            } else if code == kVK_Escape {
                hideAnimated()
            } else {
                return false
            }
        case .loading, .message, .error:
            guard code == kVK_Escape else { return false }
            hideAnimated()
        }
        return true
    }

    // MARK: - Actions de base

    private var flags: NSEvent.ModifierFlags { NSEvent.modifierFlags }

    func copy() {
        if flags.contains(.shift) {
            writePlain(selection.text)
            toast(String(localized: "Copié en texte brut"))
            return
        }
        // ⌘C dans l'app : garde la mise en forme.
        releaseKeyboard()
        later { [weak self] in
            TextInjector.copy()
            self?.toast(String(localized: "Copié"))
        }
    }

    func cut() {
        let plain = flags.contains(.shift)
        let text = selection.text
        hideNow()
        later {
            if plain {
                Self.writePlainText(text)
                TextInjector.deleteBackward()
            } else {
                TextInjector.cut()
            }
        }
    }

    func paste() {
        let plain = flags.contains(.shift)
        let text = NSPasteboard.general.string(forType: .string) ?? ""
        hideNow()
        later {
            if plain { TextInjector.replaceSelection(with: text) } else { TextInjector.paste() }
        }
    }

    func openLinks() {
        if flags.contains(.option) {
            writePlain(context.links.map(\.absoluteString).joined(separator: "\n"))
            toast(context.links.count > 1 ? String(localized: "Liens copiés") : String(localized: "Lien copié"))
            return
        }
        let background = flags.contains(.shift)
        hideAnimated()
        context.links.forEach { Self.open($0, background: background) }
    }

    func writeEmail() {
        guard let email = context.email, let url = URL(string: "mailto:\(email)") else { return }
        hideAnimated()
        NSWorkspace.shared.open(url)
    }

    func define() {
        if flags.contains(.shift), let definition = context.definition {
            writePlain(definition)
            toast(String(localized: "Définition copiée"))
            return
        }
        hideAnimated()
        if let url = URL(string: "dict://" + trimmedText.urlQueryEncoded) { NSWorkspace.shared.open(url) }
    }

    func reveal() {
        guard let url = context.fileURL else { return }
        hideAnimated()
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        if isDirectory.boolValue {
            NSWorkspace.shared.open(url)
        } else {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    func search() {
        let query = flags.contains(.option) ? "\"\(trimmedText)\"" : trimmedText
        let background = flags.contains(.shift)
        hideAnimated()
        if let url = SearchEngine.url(for: query) { Self.open(url, background: background) }
    }

    /// Traduction avec le modèle IA, affichée dans la barre. ⇧ : Google Traduction dans le navigateur.
    func translate() {
        let target = Prefs.currentTranslateTarget
        if flags.contains(.shift) {
            hideAnimated()
            let url = "https://translate.google.com/?sl=auto&tl=\(target)&op=translate&text=" + trimmedText.urlQueryEncoded
            if let url = URL(string: url) { Self.open(url, background: false) }
            return
        }
        let language = Languages.name(target).lowercased()
        let fallback = target == "en" ? String(localized: "français") : String(localized: "anglais")
        let item = AIItem(
            id: "translate", title: String(localized: "Traduction (\(language))"), icon: "character.bubble", tint: "teal",
            instruction: String(localized: """
            Traduis le texte en \(language), de façon naturelle et correcte. Si le texte est déjà en \
            \(language), traduis-le en \(fallback).
            """),
            replaces: true
        )
        run(item, forceCard: true)
    }

    func spellCheck() {
        let fixed = SpellCorrector.correct(selection.text)
        if fixed == selection.text {
            toast(String(localized: "Aucune faute détectée"))
        } else if flags.contains(.shift) {
            writePlain(fixed)
            toast(String(localized: "Correction copiée"))
        } else if selection.isEditable {
            replaceSelection(with: fixed)
        } else {
            let header = BarHeader(title: String(localized: "Orthographe corrigée"), icon: "textformat.abc", tint: .green)
            setMode(.result(header, text: fixed, canReplace: selection.mayBeEditable))
        }
    }

    // MARK: - IA

    func showAI() {
        aiIndex = 0
        setMode(.ai)
    }

    func backToActions() {
        if keyboardActive { keyboardIndex = barItems.firstIndex { $0.id == "ai" } ?? 0 }
        setMode(.actions)
    }

    /// Lance une action IA. `forceCard` : affiche toujours le résultat dans une carte (ex. traduction).
    func run(_ item: AIItem, forceCard: Bool = false) {
        // « Répondre » s'ouvre dans la fenêtre « Écrire » (3 réponses au choix).
        if item.id == "ai.reply", let onReply {
            let message = selection.text
            hideNow()
            onReply(message)
            return
        }
        let header = BarHeader(title: item.title, icon: item.icon, tint: item.color)
        setMode(.loading(header))

        let text = selection.text
        let editable = selection.isEditable
        let mayReplace = item.replaces && selection.mayBeEditable
        // Remplacement direct dans le champ : on attend le texte complet. Sinon, la carte se remplit en direct.
        let showsCard = !(item.replaces && editable && !forceCard)
        var onPartial: AIClient.Partial?
        if showsCard {
            onPartial = { [weak self] partial in
                guard let self else { return }
                showPartial(partial, header: header, canReplace: mayReplace)
            }
        }
        task?.cancel()
        task = Task {
            defer { isStreaming = false }
            do {
                let output = try await AIClient.run(instruction: item.instruction, text: text, onPartial: onPartial)
                isStreaming = false
                guard !Task.isCancelled else { return }
                ResultHistory.shared.record(title: item.title, icon: item.icon, tint: item.tint,
                                            input: text, output: output, diffable: true)
                if item.replaces, editable, !forceCard {
                    replaceSelection(with: output)
                } else {
                    setMode(.result(header, text: output, canReplace: mayReplace))
                }
            } catch {
                guard !Task.isCancelled else { return }
                setMode(.error(error.localizedDescription))
            }
        }
    }

    // MARK: - Résultats

    /// Affiche la réponse en cours d'arrivée (la première fois avec l'animation habituelle).
    private func showPartial(_ partial: String, header: BarHeader, canReplace: Bool) {
        guard task?.isCancelled == false else { return }
        if isStreaming {
            if case .result = mode { mode = .result(header, text: partial, canReplace: canReplace) }
        } else if case .loading = mode {
            isStreaming = true
            setMode(.result(header, text: partial, canReplace: canReplace))
        }
    }

    func replaceSelection(with text: String) {
        hideNow()
        later { TextInjector.replaceSelection(with: text) }
    }

    func copyResult(_ text: String) {
        writePlain(text)
        withAnimation(.snappy) { justCopied = true }
    }

    func close() { hideAnimated() }

    // MARK: - Utilitaires

    private func writePlain(_ text: String) { Self.writePlainText(text) }

    private static func writePlainText(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private static func open(_ url: URL, background: Bool) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = !background
        NSWorkspace.shared.open(url, configuration: configuration, completionHandler: nil)
    }

    private func toast(_ text: String) {
        setMode(.message(text))
        task?.cancel()
        task = Task {
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            hideAnimated()
        }
    }

    /// Laisse le temps à l'app cible de récupérer le clavier avant de simuler des touches.
    private func later(_ action: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: .milliseconds(90))
            action()
        }
    }
}

extension BarModel {
    /// Ferme la barre et passe la sélection à la fenêtre « Écrire ».
    func openInCompose() {
        let text = selection.text
        hideNow()
        onCompose?(text)
    }
}
