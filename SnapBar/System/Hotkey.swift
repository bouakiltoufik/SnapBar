import AppKit
import Carbon.HIToolbox

/// Raccourci clavier global (API Carbon : fonctionne dans toutes les apps, sans permission en plus).
final class HotkeyManager {
    static let shared = HotkeyManager()

    /// Raccourci de la barre (sélection actuelle).
    var onPress: (() -> Void)?
    /// Raccourci de la fenêtre « Écrire ».
    var onCompose: (() -> Void)?
    /// Raccourci « Capturer le texte ».
    var onCapture: (() -> Void)?
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var handlerInstalled = false

    /// Les raccourcis gérés : identifiant + clés de réglages.
    private struct Slot {
        let id: UInt32
        let enabled: String
        let keyCode: String
        let modifiers: String
    }

    private static let slots = [
        Slot(id: 1, enabled: Prefs.hotkeyEnabled, keyCode: Prefs.hotkeyKeyCode, modifiers: Prefs.hotkeyModifiers),
        Slot(id: 2, enabled: Prefs.composeEnabled, keyCode: Prefs.composeKeyCode, modifiers: Prefs.composeModifiers),
        Slot(id: 3, enabled: Prefs.captureEnabled, keyCode: Prefs.captureKeyCode, modifiers: Prefs.captureModifiers),
    ]

    /// (Ré)enregistre les raccourcis d'après les réglages.
    func reload() {
        unregister()
        let defaults = UserDefaults.standard
        for slot in Self.slots where defaults.bool(forKey: slot.enabled) {
            let keyCode = UInt32(defaults.integer(forKey: slot.keyCode))
            let raw = UInt(defaults.integer(forKey: slot.modifiers))
            register(id: slot.id, keyCode: keyCode, modifiers: NSEvent.ModifierFlags(rawValue: raw))
        }
    }

    /// Désactive tous les raccourcis (pendant l'enregistrement d'une nouvelle combinaison).
    func unregister() {
        refs.values.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
    }

    fileprivate func fire(_ id: UInt32) {
        switch id {
        case 1: onPress?()
        case 2: onCompose?()
        case 3: onCapture?()
        default: break
        }
    }

    private func register(id: UInt32, keyCode: UInt32, modifiers: NSEvent.ModifierFlags) {
        installHandlerIfNeeded()
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x534E_4150), id: id) // 'SNAP'
        RegisterEventHotKey(keyCode, Self.carbonFlags(modifiers), hotKeyID, GetApplicationEventTarget(), 0, &ref)
        if let ref { refs[id] = ref }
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
        case kVK_Space: String(localized: "Espace")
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
    _: EventHandlerCallRef?, _ event: EventRef?, _: UnsafeMutableRawPointer?
) -> OSStatus {
    var hotKeyID = EventHotKeyID()
    GetEventParameter(
        event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
        nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
    )
    let id = hotKeyID.id
    Task { @MainActor in HotkeyManager.shared.fire(id) }
    return noErr
}
