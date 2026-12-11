import AppKit
import ApplicationServices

/// Permission « Accessibilité » : nécessaire pour lire la sélection et simuler ⌘C / ⌘V.
enum Accessibility {
    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Affiche la demande système d'autorisation.
    static func prompt() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
