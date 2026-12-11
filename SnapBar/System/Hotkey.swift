import AppKit
import Carbon.HIToolbox

/// Raccourci clavier global (API Carbon : fonctionne dans toutes les apps, sans permission en plus).
final class HotkeyManager {
    static let shared = HotkeyManager()

    var onPress: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var handlerInstalled = false

    /// (Ré)enregistre le raccourci d'après les réglages.
    func reload() {
        unregister()
        guard UserDefaults.standard.bool(forKey: Prefs.hotkeyEnabled) else { return }
        let keyCode = UInt32(UserDefaults.standard.integer(forKey: Prefs.hotkeyKeyCode))
        let raw = UInt(UserDefaults.standard.integer(forKey: Prefs.hotkeyModifiers))
        register(keyCode: keyCode, modifiers: NSEvent.ModifierFlags(rawValue: raw))
    }

    func unregister() {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        hotKeyRef = nil
    }

    private func register(keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        installHandlerIfNeeded()
        let hotKeyID = EventHotKeyID(signature: OSType(0x534E_4150), id: 1) // 'SNAP'
        RegisterEventHotKey(keyCode, Self.carbonFlags(modifiers), hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    private func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), hotKeyHandler, 1, &spec, nil, nil)
        handlerInstalled = true
    }

    private static func carbonFlags(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var result = 0
        if flags.contains(.command) { result |= cmdKey }
        if flags.contains(.option) { result |= optionKey }
        if flags.contains(.control) { result |= controlKey }
        if flags.contains(.shift) { result |= shiftKey }
        return UInt32(result)
    }

    /// Texte lisible du raccourci, ex. « ⌃⌘P ».
    static func label(modifiers raw: Int, key: String) -> String {
        let flags = NSEvent.ModifierFlags(rawValue: UInt(raw))
        var text = ""
        if flags.contains(.control) { text += "⌃" }
        if flags.contains(.option) { text += "⌥" }
        if flags.contains(.shift) { text += "⇧" }
        if flags.contains(.command) { text += "⌘" }
        return text + key
    }

    /// Nom de la touche à afficher.
    static func keyName(for event: NSEvent) -> String {
        switch Int(event.keyCode) {
        case kVK_Space: "Espace"
        case kVK_Return: "↩"
        case kVK_Tab: "⇥"
        case kVK_LeftArrow: "←"
        case kVK_RightArrow: "→"
        case kVK_UpArrow: "↑"
        case kVK_DownArrow: "↓"
        default: (event.charactersIgnoringModifiers ?? "?").uppercased()
        }
    }
}

/// Appelé par Carbon (hors acteur) : on repasse sur le fil principal.
private nonisolated func hotKeyHandler(
    _: EventHandlerCallRef?, _: EventRef?, _: UnsafeMutableRawPointer?
) -> OSStatus {
    Task { @MainActor in HotkeyManager.shared.onPress?() }
    return noErr
}
