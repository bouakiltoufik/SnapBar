import AppKit
import CoreGraphics

/// Simule les raccourcis clavier ⌘C / ⌘X / ⌘V dans l'app au premier plan,
/// en préservant le contenu du presse-papiers de l'utilisateur.
enum TextInjector {
    /// Pendant ce délai, la barre ignore les touches (ce sont nos propres raccourcis simulés).
    static var ignoreEventsUntil = Date.distantPast

    private enum Key: CGKeyCode {
        case x = 7, c = 8, v = 9, delete = 51
    }

    static func copy() { press(.c) }
    static func cut() { press(.x) }
    static func paste() { press(.v) }

    /// Bureaux à distance : colle avec ⌃V (côté Windows, ⌘ n'est pas toujours traduit en Ctrl).
    /// Le presse-papiers n'est pas restauré : Windows lit son contenu avec un léger retard.
    static func pasteInRemoteApp(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            press(.v, flags: .maskControl)
        }
    }

    /// Efface la sélection (touche ⌫).
    static func deleteBackward() { press(.delete, flags: []) }

    /// Remplace la sélection courante par `text` (via un collage), puis restaure le presse-papiers.
    static func replaceSelection(with text: String) {
        let snapshot = PasteboardSnapshot()
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        let ourChange = pasteboard.changeCount

        Task {
            try? await Task.sleep(for: .milliseconds(60))
            paste()
            try? await Task.sleep(for: .milliseconds(600))
            // Ne restaure que si personne n'a copié autre chose entre-temps.
            if NSPasteboard.general.changeCount == ourChange { snapshot.restore() }
        }
    }

    private static func press(_ key: Key, flags: CGEventFlags = .maskCommand) {
        ignoreEventsUntil = Date().addingTimeInterval(0.4)
        let source = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: key.rawValue, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: key.rawValue, keyDown: false)
        down?.flags = flags
        up?.flags = flags
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}

/// Copie complète du presse-papiers (tous les types), pour le remettre tel quel ensuite.
struct PasteboardSnapshot {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    init(_ pasteboard: NSPasteboard = .general) {
        items = (pasteboard.pasteboardItems ?? []).map { item in
            var data: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let value = item.data(forType: type) { data[type] = value }
            }
            return data
        }
    }

    func restore(_ pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        let restored = items.map { entry -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (type, value) in entry { item.setData(value, forType: type) }
            return item
        }
        if !restored.isEmpty { pasteboard.writeObjects(restored) }
    }
}
