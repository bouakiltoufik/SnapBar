import AppKit
import Carbon.HIToolbox

/// Mode « Répondre » : 3 réponses prêtes à un message reçu.
extension ComposeModel {
    /// Réponses lisibles pendant leur arrivée (le texte partiel est découpé au fil de l'eau).
    var partialDrafts: [ReplyDraft] { ReplyDraft.parse(partial) }

    func generateReplies() {
        let message = replyMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = replyNote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            NSSound.beep()
            return
        }
        lastRequest = { [weak self] in self?.generateReplies() }
        setPhase(.loading(String(localized: "Réponses")))
        task?.cancel()
        task = Task {
            do {
                let output = try await AIClient.reply(to: message, note: note) { self.partial = $0 }
                guard !Task.isCancelled else { return }
                let drafts = ReplyDraft.parse(output).filter { !$0.text.isEmpty }
                for draft in drafts {
                    ResultHistory.shared.record(
                        title: String(localized: "Réponse · \(draft.label)"),
                        icon: "arrowshape.turn.up.left.fill",
                        tint: "mint",
                        input: message,
                        output: draft.text
                    )
                }
                if drafts.isEmpty {
                    setPhase(.error(String(localized: "Le modèle n'a pas proposé de réponse. Réessaie.")))
                } else {
                    setPhase(.drafts(drafts))
                }
            } catch {
                guard !Task.isCancelled else { return }
                setPhase(.error(error.localizedDescription))
            }
        }
    }

    /// Ouvre la réponse choisie : on peut alors l'insérer, la copier, la retoucher.
    func choose(_ draft: ReplyDraft) {
        show(ComposeResult(
            title: String(localized: "Réponse · \(draft.label)"), icon: "arrowshape.turn.up.left.fill", tint: .mint,
            output: draft.text, diff: nil,
            source: .reply(message: replyMessage.trimmingCharacters(in: .whitespacesAndNewlines),
                           note: replyNote.trimmingCharacters(in: .whitespacesAndNewlines))
        ))
    }

    /// ⌘1–3 ou ↩ (la première) : choisir ; ⌘R : 3 autres ; ⌘E : modifier la consigne.
    func handleDraftsKey(_ drafts: [ReplyDraft], code: Int, command: Bool, plainReturn: Bool) -> Bool {
        if plainReturn, let first = drafts.first {
            choose(first)
            return true
        }
        guard command else { return false }
        switch code {
        case kVK_ANSI_R: retry()
        case kVK_ANSI_E: editResult()
        default:
            guard let index = Self.digit(code), index < drafts.count else { return false }
            choose(drafts[index])
        }
        return true
    }
}
