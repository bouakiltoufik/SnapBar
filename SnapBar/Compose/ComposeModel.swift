import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Résultat affiché dans la fenêtre « Écrire ».
struct ComposeResult {
    enum Source {
        case action(AIItem, input: String)
        case ask(String)
    }

    let title: String
    let icon: String
    let tint: Color
    let output: String
    let diff: [DiffSegment]?
    let source: Source

    var changes: Int { diff.map(TextDiff.changeCount) ?? 0 }
    var prompt: String? {
        if case let .ask(prompt) = source { prompt } else { nil }
    }
}

/// État et logique de la fenêtre « Écrire » (saisie libre, actions IA, question libre).
@Observable
final class ComposeModel {
    enum Mode: String { case write, ask }

    enum Phase {
        case editing
        case loading(String)
        case result(ComposeResult)
        case error(String)
    }

    var mode: Mode = .write
    var text = ""
    var prompt = ""
    private(set) var phase: Phase = .editing
    var showDiff = false
    var copied = false
    private(set) var targetAppName: String?
    /// Petit message au-dessus du champ (ex. texte lu sur l'écran, à vérifier).
    private(set) var notice: String?
    /// Réponse en cours d'arrivée (affichée sous l'indicateur de chargement).
    private(set) var partial = ""
    /// Change à chaque ouverture : la vue redonne le focus au champ de saisie.
    private(set) var focusToken = 0

    @ObservationIgnored var close: () -> Void = {}
    @ObservationIgnored var insert: (String) -> Void = { _ in }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var closedAt = Date.distantPast
    @ObservationIgnored private var historyIndex: Int?
    /// Dernière demande envoyée à l'IA (pour « Réessayer »).
    @ObservationIgnored private var lastRequest: (() -> Void)?

    // MARK: - Actions disponibles

    /// Actions IA activées, « Corriger » en premier (⌘↩).
    var actions: [AIItem] {
        var items = ActionStore.shared.ai.filter(\.enabled)
        if let index = items.firstIndex(where: { $0.id == "ai.correct" }) {
            items.insert(items.remove(at: index), at: 0)
        }
        return Array(items.prefix(9))
    }

    /// Retouches proposées après une réponse en mode Demander.
    static let refinements: [AIItem] = [
        AIItem(id: "refine.warm", title: "Plus chaleureux", icon: "face.smiling", tint: "orange",
               instruction: "Réécris ce texte sur un ton plus chaleureux et amical, dans la même langue.", replaces: true),
        AIItem(id: "refine.formal", title: "Plus formel", icon: "briefcase.fill", tint: "indigo",
               instruction: "Réécris ce texte sur un ton plus formel et professionnel, dans la même langue.", replaces: true),
        AIItem(id: "refine.short", title: "Plus court", icon: "scissors", tint: "pink",
               instruction: "Raccourcis ce texte en gardant l'essentiel, dans la même langue.", replaces: true),
        AIItem(id: "refine.english", title: "En anglais", icon: "globe.americas.fill", tint: "teal",
               instruction: "Traduis ce texte en anglais naturel.", replaces: true),
    ]

    var isLoading: Bool {
        if case .loading = phase { true } else { false }
    }

    var providerName: String {
        switch Prefs.currentProvider {
        case .local: Prefs.currentLocalModel
        case .claude: "Claude"
        }
    }

    // MARK: - Ouverture / fermeture

    /// Prépare la fenêtre : reprend la sélection, ou le brouillon s'il est récent.
    func prepare(selection: String?, appName: String?, notice: String? = nil) {
        targetAppName = appName
        self.notice = notice
        copied = false
        task?.cancel()
        historyIndex = nil
        if Date().timeIntervalSince(closedAt) > 300 {
            text = ""
            prompt = ""
            phase = .editing
            mode = Mode(rawValue: Prefs.string(Prefs.composeMode, default: "write")) ?? .write
        }
        if case .loading = phase { phase = .editing }
        if let selection, !selection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            text = selection
            mode = .write
            phase = .editing
        } else if notice != nil {
            mode = .write
            phase = .editing
        }
        focusToken += 1
    }

    func didClose() {
        task?.cancel()
        if case .loading = phase { phase = .editing }
        closedAt = Date()
    }

    func toggleMode() {
        guard !isLoading else { return }
        withAnimation(.snappy(duration: 0.18)) {
            mode = mode == .write ? .ask : .write
            phase = .editing
        }
        focusToken += 1
    }

    // MARK: - IA

    func run(_ item: AIItem) {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else {
            NSSound.beep()
            return
        }
        remember(input)
        perform(item, input: input)
    }

    func ask() {
        let request = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !request.isEmpty else {
            NSSound.beep()
            return
        }
        lastRequest = { [weak self] in self?.ask() }
        setPhase(.loading("Rédaction"))
        task?.cancel()
        task = Task {
            do {
                let output = try await AIClient.ask(request) { self.partial = $0 }
                guard !Task.isCancelled else { return }
                show(ComposeResult(title: "Réponse", icon: "sparkles", tint: .purple,
                                   output: output, diff: nil, source: .ask(request)))
            } catch {
                guard !Task.isCancelled else { return }
                setPhase(.error(error.localizedDescription))
            }
        }
    }

    /// Applique une retouche au résultat actuel (mode Demander).
    func refine(_ item: AIItem) {
        guard case let .result(result) = phase else { return }
        perform(item, input: result.output)
    }

    func retry() {
        lastRequest?()
    }

    func cancel() {
        task?.cancel()
        setPhase(.editing)
    }

    /// Reprend le résultat dans le champ pour le retravailler.
    func editResult() {
        if case let .result(result) = phase {
            text = result.output
            mode = .write
        }
        setPhase(.editing)
        focusToken += 1
    }

    func copyResult() {
        guard case let .result(result) = phase else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(result.output, forType: .string)
        withAnimation(.snappy) { copied = true }
    }

    func insertResult() {
        guard case let .result(result) = phase else { return }
        insert(result.output)
    }

    /// ⇧↩ : copie le texte saisi (sans IA) et ferme.
    func copyText() {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return NSSound.beep() }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(input, forType: .string)
        close()
    }

    /// ⌥↩ : insère le texte saisi tel quel (sans IA) dans l'app d'origine.
    func insertText() {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return NSSound.beep() }
        insert(input)
    }

    /// Debug / démo : affiche directement un résultat.
    func show(_ result: ComposeResult) {
        copied = false
        // Texte final par défaut ; les différences restent à un clic (à droite).
        showDiff = false
        setPhase(.result(result))
    }

    private func perform(_ item: AIItem, input: String) {
        lastRequest = { [weak self] in self?.perform(item, input: input) }
        setPhase(.loading(item.title))
        task?.cancel()
        task = Task {
            do {
                let output = try await AIClient.run(instruction: item.instruction, text: input) { self.partial = $0 }
                guard !Task.isCancelled else { return }
                show(ComposeResult(
                    title: item.title, icon: item.icon, tint: item.color, output: output,
                    diff: TextDiff.segments(from: input, to: output), source: .action(item, input: input)
                ))
            } catch {
                guard !Task.isCancelled else { return }
                setPhase(.error(error.localizedDescription))
            }
        }
    }

    private func setPhase(_ newPhase: Phase) {
        partial = ""
        withAnimation(.snappy(duration: 0.2)) { phase = newPhase }
    }

    // MARK: - Historique (↑ dans un champ vide)

    private var history: [String] {
        get { UserDefaults.standard.stringArray(forKey: Prefs.composeHistory) ?? [] }
        set { UserDefaults.standard.set(Array(newValue.prefix(20)), forKey: Prefs.composeHistory) }
    }

    private func remember(_ input: String) {
        history = [input] + history.filter { $0 != input }
    }

    private func browseHistory(older: Bool) -> Bool {
        let items = history
        guard !items.isEmpty else { return false }
        let next = older ? (historyIndex.map { $0 + 1 } ?? 0) : (historyIndex ?? 0) - 1
        guard next < items.count else { return true }
        if next < 0 {
            historyIndex = nil
            text = ""
        } else {
            historyIndex = next
            text = items[next]
        }
        return true
    }

    // MARK: - Clavier

    /// Raccourcis de la fenêtre. Retourne faux pour laisser la touche au champ de saisie.
    func handleKey(_ event: NSEvent) -> Bool {
        let code = Int(event.keyCode)
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let command = flags == .command
        let isReturn = code == kVK_Return || code == kVK_ANSI_KeypadEnter

        if code == kVK_Escape {
            if isLoading { cancel() } else { close() }
            return true
        }
        if command, code == kVK_ANSI_W {
            close()
            return true
        }

        switch phase {
        case .editing:
            return handleEditingKey(code: code, flags: flags, isReturn: isReturn)
        case let .result(result):
            return handleResultKey(code: code, command: command, plainReturn: isReturn && flags.isEmpty,
                                   canRefine: result.prompt != nil)
        case .error:
            if (isReturn && flags.isEmpty) || (command && code == kVK_ANSI_R) {
                retry()
            } else if command, code == kVK_ANSI_E {
                editResult()
            } else {
                return false
            }
            return true
        case .loading:
            return true
        }
    }

    private func handleResultKey(code: Int, command: Bool, plainReturn: Bool, canRefine: Bool) -> Bool {
        if plainReturn {
            insertResult()
            return true
        }
        guard command else { return false }
        switch code {
        case kVK_ANSI_C: copyResult()
        case kVK_ANSI_E: editResult()
        case kVK_ANSI_R: retry()
        default:
            guard canRefine, let index = Self.digit(code), index < Self.refinements.count else { return false }
            refine(Self.refinements[index])
        }
        return true
    }

    private func handleEditingKey(code: Int, flags: NSEvent.ModifierFlags, isReturn: Bool) -> Bool {
        let command = flags == .command
        if code == kVK_Tab, flags.isEmpty {
            toggleMode()
            return true
        }
        switch mode {
        case .write:
            if isReturn, flags == .shift {
                copyText()
                return true
            }
            if isReturn, flags == .option {
                insertText()
                return true
            }
            if command, isReturn, let first = actions.first {
                run(first)
                return true
            }
            if command, let index = Self.digit(code), index < actions.count {
                run(actions[index])
                return true
            }
            if flags.isEmpty, code == kVK_UpArrow, text.isEmpty || historyIndex != nil {
                return browseHistory(older: true)
            }
            if flags.isEmpty, code == kVK_DownArrow, historyIndex != nil {
                return browseHistory(older: false)
            }
        case .ask:
            if isReturn, flags.isEmpty || command {
                ask()
                return true
            }
        }
        return false
    }

    /// ⌘1 … ⌘9 → 0 … 8.
    private static func digit(_ code: Int) -> Int? {
        let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                      kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        return digits.firstIndex(of: code)
    }
}
