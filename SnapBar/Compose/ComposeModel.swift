import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Résultat affiché dans la fenêtre « Écrire ».
struct ComposeResult {
    enum Source {
        case action(AIItem, input: String)
        case ask(String)
        case reply(message: String, note: String)
        /// Rouvert depuis l'historique.
        case history(HistoryEntry)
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

    /// Réponse rédigée (Demander, Répondre) : on propose les retouches (plus chaleureux…).
    var canRefine: Bool {
        switch source {
        case .ask, .reply: true
        case .action, .history: false
        }
    }
}

/// État et logique de la fenêtre « Écrire » (saisie libre, actions IA, question libre).
@Observable
final class ComposeModel {
    enum Mode: String, CaseIterable { case write, ask, reply }

    enum Phase {
        case editing
        case loading(String)
        case result(ComposeResult)
        case drafts([ReplyDraft])
        case history
        case error(String)
    }

    var mode: Mode = .write
    var text = ""
    var prompt = ""
    /// Mode Répondre : message reçu, et ce que l'utilisateur veut répondre (facultatif).
    var replyMessage = ""
    var replyNote = ""
    private(set) var phase: Phase = .editing
    var showDiff = false
    var copied = false
    private(set) var targetAppName: String?
    /// Petit message au-dessus du champ (ex. texte lu sur l'écran, à vérifier).
    var notice: String?
    /// Informations repérées dans le texte capturé (tableau, rendez-vous, téléphone…).
    var extracted: [ExtractedItem] = []
    /// Retour visuel après un clic sur une information (« Copié »…).
    var flashedItemID: String?
    var flashMessage = ""
    /// Recherche dans l'historique.
    var historyQuery = ""
    /// Écran à retrouver en quittant l'historique.
    @ObservationIgnored var previousPhase: Phase = .editing
    /// Réponse en cours d'arrivée (affichée sous l'indicateur de chargement).
    var partial = ""
    /// Change à chaque ouverture : la vue redonne le focus au champ de saisie.
    var focusToken = 0

    @ObservationIgnored var close: () -> Void = {}
    @ObservationIgnored var insert: (String) -> Void = { _ in }
    @ObservationIgnored var task: Task<Void, Never>?
    @ObservationIgnored private var closedAt = Date.distantPast
    @ObservationIgnored var historyIndex: Int?
    /// Dernière demande envoyée à l'IA (pour « Réessayer »).
    @ObservationIgnored var lastRequest: (() -> Void)?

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
        AIItem(id: "refine.warm", title: String(localized: "Plus chaleureux"), icon: "face.smiling", tint: "orange",
               instruction: String(localized: "Réécris ce texte sur un ton plus chaleureux et amical, dans la même langue."),
               replaces: true),
        AIItem(id: "refine.formal", title: String(localized: "Plus formel"), icon: "briefcase.fill", tint: "indigo",
               instruction: String(localized: "Réécris ce texte sur un ton plus formel et professionnel, dans la même langue."),
               replaces: true),
        AIItem(id: "refine.short", title: String(localized: "Plus court"), icon: "scissors", tint: "pink",
               instruction: String(localized: "Raccourcis ce texte en gardant l'essentiel, dans la même langue."),
               replaces: true),
        AIItem(id: "refine.english", title: String(localized: "En anglais"), icon: "globe.americas.fill", tint: "teal",
               instruction: String(localized: "Traduis ce texte en anglais naturel."), replaces: true),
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
    func prepare(
        selection: String?, appName: String?, notice: String? = nil, replyTo: String? = nil,
        extracted: [ExtractedItem] = []
    ) {
        targetAppName = appName
        self.notice = notice
        self.extracted = extracted
        flashedItemID = nil
        copied = false
        task?.cancel()
        historyIndex = nil
        if Date().timeIntervalSince(closedAt) > 300 {
            text = ""
            prompt = ""
            replyMessage = ""
            replyNote = ""
            phase = .editing
            mode = Mode(rawValue: Prefs.string(Prefs.composeMode, default: "write")) ?? .write
        }
        if case .loading = phase { phase = .editing }
        if case .history = phase { phase = previousPhase }
        if let selection, !selection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            text = selection
            mode = .write
            phase = .editing
        } else if notice != nil {
            mode = .write
            phase = .editing
        }
        if let replyTo {
            replyMessage = replyTo
            replyNote = ""
            mode = .reply
            phase = .editing
        }
        focusToken += 1
    }

    func didClose() {
        task?.cancel()
        if case .loading = phase { phase = .editing }
        closedAt = Date()
    }

    /// ⇥ : Écrire → Demander → Répondre → Écrire.
    func toggleMode() {
        let all = Mode.allCases
        setMode(all[((all.firstIndex(of: mode) ?? 0) + 1) % all.count])
    }

    func setMode(_ newMode: Mode) {
        guard !isLoading else { return }
        // Passer à Répondre avec un texte déjà saisi (ou capturé) : c'est le message auquel répondre.
        if newMode == .reply, replyMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            replyMessage = text
        }
        phase = .editing
        withAnimation(.snappy(duration: 0.18)) { mode = newMode }
        focusToken += 1
    }

    // MARK: - IA

    func run(_ item: AIItem) {
        if item.id == "ai.reply" { return setMode(.reply) }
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
        setPhase(.loading(String(localized: "Rédaction")))
        task?.cancel()
        task = Task {
            do {
                let output = try await AIClient.ask(request) { self.partial = $0 }
                guard !Task.isCancelled else { return }
                ResultHistory.shared.record(title: String(localized: "Réponse"), icon: "sparkles", tint: "purple",
                                            input: request, output: output)
                show(ComposeResult(title: String(localized: "Réponse"), icon: "sparkles", tint: .purple,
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

    /// Reprend le résultat dans le champ pour le retravailler (Répondre : revient au message et à la consigne).
    func editResult() {
        if case let .result(result) = phase {
            if case let .reply(message, note) = result.source {
                replyMessage = message
                replyNote = note
                mode = .reply
            } else {
                notice = nil
                extracted = []
                text = result.output
                mode = .write
            }
        } else if case .drafts = phase {
            mode = .reply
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

    /// Clic sur une information repérée : copier, ouvrir, ajouter au Calendrier.
    func perform(_ item: ExtractedItem) {
        flashMessage = Extractor.perform(item)
        flashedItemID = item.id
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            if flashedItemID == item.id { flashedItemID = nil }
        }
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
                ResultHistory.shared.record(title: item.title, icon: item.icon, tint: item.tint,
                                            input: input, output: output, diffable: true)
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

    func setPhase(_ newPhase: Phase) {
        partial = ""
        // Sans animation : un fondu entre la saisie et le résultat pouvait rester bloqué
        // (le résultat était prêt, mais la fenêtre restait sur la saisie).
        phase = newPhase
    }

    // MARK: - Historique (↑ dans un champ vide)

    private var history: [String] {
        get { UserDefaults.standard.stringArray(forKey: Prefs.composeHistory) ?? [] }
        set { UserDefaults.standard.set(Array(newValue.prefix(20)), forKey: Prefs.composeHistory) }
    }

    private func remember(_ input: String) {
        history = [input] + history.filter { $0 != input }
    }

    func browseHistory(older: Bool) -> Bool {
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
}
