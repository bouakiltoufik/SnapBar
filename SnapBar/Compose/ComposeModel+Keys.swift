import AppKit
import Carbon.HIToolbox

/// Raccourcis clavier de la fenêtre « Écrire ».
extension ComposeModel {
    /// Raccourcis de la fenêtre. Retourne faux pour laisser la touche au champ de saisie.
    func handleKey(_ event: NSEvent) -> Bool {
        let code = Int(event.keyCode)
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let command = flags == .command
        let isReturn = code == kVK_Return || code == kVK_ANSI_KeypadEnter

        if code == kVK_Escape {
            if isLoading {
                cancel()
            } else if case .history = phase {
                toggleHistory()
            } else {
                close()
            }
            return true
        }
        if command, code == kVK_ANSI_W {
            close()
            return true
        }
        if command, code == kVK_ANSI_Y, !isLoading {
            toggleHistory()
            return true
        }

        switch phase {
        case .editing:
            return handleEditingKey(code: code, flags: flags, isReturn: isReturn)
        case let .result(result):
            return handleResultKey(code: code, command: command, plainReturn: isReturn && flags.isEmpty,
                                   canRefine: result.canRefine)
        case let .drafts(drafts):
            return handleDraftsKey(drafts, code: code, command: command, plainReturn: isReturn && flags.isEmpty)
        case .error:
            if (isReturn && flags.isEmpty) || (command && code == kVK_ANSI_R) {
                retry()
            } else if command, code == kVK_ANSI_E {
                editResult()
            } else {
                return false
            }
            return true
        case .history:
            return handleHistoryKey(code: code, command: command, plainReturn: isReturn && flags.isEmpty)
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
        case .reply:
            if isReturn, command {
                generateReplies()
                return true
            }
        }
        return false
    }

    /// ⌘1 … ⌘9 → 0 … 8.
    static func digit(_ code: Int) -> Int? {
        let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                      kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        return digits.firstIndex(of: code)
    }
}
