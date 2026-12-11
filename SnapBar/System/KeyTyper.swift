import AppKit
import Carbon.HIToolbox

/// Tape un texte touche par touche, pour les bureaux à distance (Windows App…) où coller est bloqué.
/// Chaque caractère est envoyé avec la vraie touche de la disposition clavier du Mac (et son caractère),
/// pour fonctionner que le bureau à distance soit en mode « scancode » ou « Unicode ».
enum KeyTyper {
    struct Stroke: Equatable {
        let keyCode: CGKeyCode
        let flags: CGEventFlags
    }

    /// Touches à presser pour un caractère : une seule, ou deux avec une touche morte (ex. ^ puis e → ê).
    struct KeyMap {
        var direct: [String: Stroke] = [:]
        var dead: [String: [Stroke]] = [:]

        func strokes(for character: String) -> [Stroke]? {
            switch character {
            case "\n": [Stroke(keyCode: CGKeyCode(kVK_Return), flags: [])]
            case "\t": [Stroke(keyCode: CGKeyCode(kVK_Tab), flags: [])]
            default: direct[character].map { [$0] } ?? dead[character]
            }
        }
    }

    private static let shiftKey = CGKeyCode(kVK_Shift)
    private static let optionKey = CGKeyCode(kVK_Option)

    /// Tape le texte (environ 100 caractères par seconde).
    static func type(_ text: String) async {
        let map = currentKeyMap()
        let source = CGEventSource(stateID: .combinedSessionState)
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        for character in normalized {
            let string = String(character)
            TextInjector.ignoreEventsUntil = Date().addingTimeInterval(0.5)
            if let strokes = map.strokes(for: string) {
                for (index, stroke) in strokes.enumerated() {
                    press(stroke, unicode: index == strokes.count - 1 ? string : nil, source: source)
                }
            } else {
                // Caractère absent du clavier (emoji…) : envoyé tel quel.
                press(Stroke(keyCode: 0, flags: []), unicode: string, source: source)
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private static func press(_ stroke: Stroke, unicode: String?, source: CGEventSource?) {
        // Les modificateurs sont pressés « pour de vrai » : certains bureaux à distance n'écoutent que ça.
        let modifiers: [(CGKeyCode, CGEventFlags)] = [(shiftKey, .maskShift), (optionKey, .maskAlternate)]
            .filter { stroke.flags.contains($0.1) }
        var held: CGEventFlags = []
        for (key, flag) in modifiers {
            held.insert(flag)
            post(key, down: true, flags: held, unicode: nil, source: source)
        }
        post(stroke.keyCode, down: true, flags: held, unicode: unicode, source: source)
        post(stroke.keyCode, down: false, flags: held, unicode: unicode, source: source)
        for (key, flag) in modifiers.reversed() {
            held.remove(flag)
            post(key, down: false, flags: held, unicode: nil, source: source)
        }
    }

    private static func post(_ key: CGKeyCode, down: Bool, flags: CGEventFlags, unicode: String?, source: CGEventSource?) {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { return }
        event.flags = flags
        if let unicode {
            let units = Array(unicode.utf16)
            event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
        }
        event.post(tap: .cghidEventTap)
    }

    /// Construit la table caractère → touches à partir de la disposition clavier active (AZERTY, QWERTY…).
    static func currentKeyMap() -> KeyMap {
        var map = KeyMap()
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return map }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        data.withUnsafeBytes { raw in
            guard let layout = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return }
            var deadKeys: [(Stroke, UInt32)] = []
            forEachKey(layout, deadState: 0) { stroke, string, deadState in
                if isPrintable(string) {
                    if map.direct[string] == nil { map.direct[string] = stroke }
                } else if string.isEmpty, deadState != 0 {
                    deadKeys.append((stroke, deadState))
                }
            }
            // Caractères obtenus avec une touche morte (ê, ë, ñ…).
            for (deadStroke, state) in deadKeys {
                forEachKey(layout, deadState: state) { stroke, string, _ in
                    guard isPrintable(string), string.unicodeScalars.count == 1,
                          map.direct[string] == nil, map.dead[string] == nil else { return }
                    map.dead[string] = [deadStroke, stroke]
                }
            }
        }
        return map
    }

    /// Modificateurs essayés : aucun, ⇧, ⌥, ⇧⌥ (valeur Carbon pour UCKeyTranslate + drapeaux CGEvent).
    private static let combos: [(UInt32, CGEventFlags)] = [
        (0, []),
        (UInt32(Carbon.shiftKey >> 8), .maskShift),
        (UInt32(Carbon.optionKey >> 8), .maskAlternate),
        (UInt32((Carbon.shiftKey | Carbon.optionKey) >> 8), [.maskShift, .maskAlternate]),
    ]

    /// Appelle `body` pour chaque touche × modificateurs, avec le texte produit et l'état « touche morte ».
    private static func forEachKey(
        _ layout: UnsafePointer<UCKeyboardLayout>, deadState initial: UInt32,
        _ body: (Stroke, String, UInt32) -> Void
    ) {
        let keyboardType = UInt32(LMGetKbdType())
        for keyCode in 0 ..< 128 {
            for (modifiers, flags) in combos {
                var deadState = initial
                var chars = [UniChar](repeating: 0, count: 4)
                var length = 0
                UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDown), modifiers, keyboardType,
                               0, &deadState, chars.count, &length, &chars)
                let string = String(utf16CodeUnits: chars, count: length)
                body(Stroke(keyCode: CGKeyCode(keyCode), flags: flags), string, deadState)
            }
        }
    }

    private static func isPrintable(_ string: String) -> Bool {
        !string.isEmpty && !string.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) }
    }
}
