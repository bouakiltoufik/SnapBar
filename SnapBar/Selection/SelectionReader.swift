import AppKit
import ApplicationServices

/// Le texte sélectionné et ce qu'on sait de son emplacement.
struct Selection {
    let text: String
    /// Vrai si le texte est dans un champ modifiable (on peut le remplacer / coller).
    let isEditable: Bool
}

/// Lit le texte sélectionné dans l'app au premier plan.
enum SelectionReader {
    /// 1re méthode : l'API d'accessibilité (rapide, ne touche pas au presse-papiers).
    static func readViaAccessibility() -> Selection? {
        guard let element = focusedElement() else { return nil }
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &value) == .success,
              let text = value as? String,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return nil }
        return Selection(text: text, isEditable: isEditable(element))
    }

    /// Vrai si l'élément ciblé accepte la modification de son texte sélectionné.
    static func focusedElementIsEditable() -> Bool {
        focusedElement().map(isEditable) ?? false
    }

    /// 2e méthode (secours) : simule ⌘C, lit le presse-papiers puis le restaure.
    /// Utile pour les apps qui n'exposent pas la sélection (certains navigateurs, Electron…).
    static func readViaCopy() async -> String? {
        let pasteboard = NSPasteboard.general
        let snapshot = PasteboardSnapshot(pasteboard)
        let before = pasteboard.changeCount

        TextInjector.copy()

        var text: String?
        for _ in 0 ..< 12 { // jusqu'à ~300 ms
            try? await Task.sleep(for: .milliseconds(25))
            if pasteboard.changeCount != before {
                text = pasteboard.string(forType: .string)
                break
            }
        }
        if pasteboard.changeCount != before { snapshot.restore(pasteboard) }
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return text
    }

    private static func focusedElement() -> AXUIElement? {
        let system = AXUIElementCreateSystemWide()
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        // swiftlint:disable:next force_cast
        return (value as! AXUIElement) // type vérifié juste au-dessus
    }

    private static func isEditable(_ element: AXUIElement) -> Bool {
        var settable: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &settable) == .success
        else { return false }
        return settable.boolValue
    }
}
