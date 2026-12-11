import AppKit
import ApplicationServices

/// Peut-on écrire là où se trouve la sélection ?
enum Editability {
    case yes, no, unknown
}

/// Le texte sélectionné et ce qu'on sait de son emplacement.
struct Selection {
    let text: String
    let editability: Editability

    /// Vrai seulement si on est sûr que le champ est modifiable.
    var isEditable: Bool { editability == .yes }
    /// Faux seulement si on est sûr que ce n'est pas modifiable (ex. une page web).
    var mayBeEditable: Bool { editability != .no }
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
        return Selection(text: text, editability: editability(of: element))
    }

    /// État modifiable de l'élément qui a le focus.
    static func focusedEditability() -> Editability {
        focusedElement().map(editability) ?? .unknown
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

    /// Rectangle de la sélection à l'écran (coordonnées Cocoa), si l'app le fournit.
    static func selectionBounds() -> NSRect? {
        guard let element = focusedElement() else { return nil }
        var range: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &range) == .success,
              let range
        else { return nil }
        var bounds: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
                  element, kAXBoundsForRangeParameterizedAttribute as CFString, range, &bounds
              ) == .success,
              let bounds, CFGetTypeID(bounds) == AXValueGetTypeID()
        else { return nil }

        var rect = CGRect.zero
        // swiftlint:disable:next force_cast
        guard AXValueGetValue(bounds as! AXValue, .cgRect, &rect), rect.height > 0 else { return nil }
        // L'accessibilité compte depuis le haut de l'écran principal, Cocoa depuis le bas.
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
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

    private static func editability(of element: AXUIElement) -> Editability {
        var settable: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &settable) == .success
        else { return .unknown }
        return settable.boolValue ? .yes : .no
    }
}
