import AppKit
import SwiftUI

/// En-tête affiché pendant un chargement ou sur une carte de résultat.
struct BarHeader {
    let title: String
    let icon: String
    let tint: Color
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
    private(set) var selection = Selection(text: "", isEditable: false)
    var justCopied = false

    @ObservationIgnored var requestHide: (() -> Void)?
    @ObservationIgnored private var task: Task<Void, Never>?

    func reset(with selection: Selection) {
        cancel()
        self.selection = selection
        justCopied = false
        mode = .actions
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    func setMode(_ newMode: Mode) {
        withAnimation(.snappy(duration: 0.2)) { mode = newMode }
    }

    // MARK: - Infos sur la sélection

    var trimmedText: String { selection.text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Si la sélection est un lien unique, son URL.
    var detectedURL: URL? {
        let text = trimmedText
        guard !text.contains(where: \.isWhitespace) else { return nil }
        let candidate = text.hasPrefix("www.") ? "https://" + text : text
        guard let url = URL(string: candidate), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", url.host != nil
        else { return nil }
        return url
    }

    var providerName: String {
        switch Prefs.currentProvider {
        case .local: Prefs.currentLocalModel
        case .claude: "Claude"
        }
    }

    // MARK: - Actions simples

    func copy() {
        writeToPasteboard(selection.text)
        setMode(.message("Copié"))
        autoHide()
    }

    func cut() {
        requestHide?()
        TextInjector.cut()
    }

    func paste() {
        requestHide?()
        TextInjector.paste()
    }

    func openLink() {
        guard let url = detectedURL else { return }
        requestHide?()
        NSWorkspace.shared.open(url)
    }

    func search() {
        requestHide?()
        openWeb("https://www.google.com/search?q=", trimmedText)
    }

    func translate() {
        requestHide?()
        let target = Prefs.currentTranslateTarget
        openWeb("https://translate.google.com/?sl=auto&tl=\(target)&op=translate&text=", trimmedText)
    }

    func spellCheck() {
        let fixed = SpellCorrector.correct(selection.text)
        if fixed == selection.text {
            setMode(.message("Aucune faute détectée"))
            autoHide()
        } else if selection.isEditable {
            replaceSelection(with: fixed)
        } else {
            let header = BarHeader(title: "Orthographe corrigée", icon: "textformat.abc", tint: .green)
            setMode(.result(header, text: fixed, canReplace: true))
        }
    }

    // MARK: - Actions IA

    func showAI() { setMode(.ai) }
    func backToActions() { setMode(.actions) }

    func run(_ action: AIAction) {
        let header = BarHeader(title: action.title, icon: action.icon, tint: action.tint)
        setMode(.loading(BarHeader(title: action.progressTitle, icon: action.icon, tint: action.tint)))

        let text = selection.text
        let editable = selection.isEditable
        task?.cancel()
        task = Task {
            do {
                let output = try await AIClient.run(instruction: action.instruction, text: text)
                guard !Task.isCancelled else { return }
                if action.replacesSelection, editable {
                    replaceSelection(with: output)
                } else {
                    setMode(.result(header, text: output, canReplace: action.replacesSelection))
                }
            } catch {
                guard !Task.isCancelled else { return }
                setMode(.error(error.localizedDescription))
            }
        }
    }

    // MARK: - Résultats

    func replaceSelection(with text: String) {
        requestHide?()
        TextInjector.replaceSelection(with: text)
    }

    func copyResult(_ text: String) {
        writeToPasteboard(text)
        withAnimation(.snappy) { justCopied = true }
    }

    func close() { requestHide?() }

    // MARK: - Utilitaires

    private func writeToPasteboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private func openWeb(_ prefix: String, _ query: String) {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        let encoded = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        if let url = URL(string: prefix + encoded) { NSWorkspace.shared.open(url) }
    }

    private func autoHide() {
        task?.cancel()
        task = Task {
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            requestHide?()
        }
    }
}
