import AppKit
import Carbon.HIToolbox

/// Écran « Historique » : tout ce que l'IA a déjà produit, pour le réutiliser.
extension ComposeModel {
    var historyResults: [HistoryEntry] { ResultHistory.shared.search(historyQuery) }

    /// ⌘Y ou le bouton horloge : ouvre l'historique, ou revient à l'écran précédent.
    func toggleHistory() {
        if case .history = phase {
            setPhase(previousPhase)
            focusToken += 1
        } else {
            previousPhase = phase
            historyQuery = ""
            setPhase(.history)
            focusToken += 1
        }
    }

    /// Rouvre un ancien résultat : on peut l'insérer, le copier ou le modifier comme un nouveau.
    func open(_ entry: HistoryEntry) {
        lastRequest = nil
        let diff = entry.diffable && !entry.input.isEmpty ? TextDiff.segments(from: entry.input, to: entry.output) : nil
        show(ComposeResult(title: entry.title, icon: entry.icon, tint: entry.color, output: entry.output,
                           diff: diff, source: .history(entry)))
    }

    func copy(_ entry: HistoryEntry) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(entry.output, forType: .string)
        flashMessage = String(localized: "Copié")
        flashedItemID = entry.id.uuidString
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            if flashedItemID == entry.id.uuidString { flashedItemID = nil }
        }
    }

    /// ↩ : ouvre le premier résultat trouvé ; ⌘1–9 : le n-ième ; ⌘C : copie le premier.
    func handleHistoryKey(code: Int, command: Bool, plainReturn: Bool) -> Bool {
        let results = historyResults
        if plainReturn, let first = results.first {
            open(first)
            return true
        }
        guard command else { return false }
        if code == kVK_ANSI_C, let first = results.first, !NSApp.isTextSelected {
            copy(first)
            return true
        }
        guard let index = Self.digit(code), index < results.count else { return false }
        open(results[index])
        return true
    }
}

private extension NSApplication {
    /// Du texte est sélectionné dans le champ de recherche : ⌘C copie ce texte-là.
    var isTextSelected: Bool {
        guard let textView = keyWindow?.firstResponder as? NSTextView else { return false }
        return textView.selectedRange().length > 0
    }
}
