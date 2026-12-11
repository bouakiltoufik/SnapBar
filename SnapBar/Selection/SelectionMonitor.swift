import AppKit

/// Surveille la souris dans toutes les apps : après une sélection (glisser, double/triple-clic, Maj-clic),
/// lit le texte sélectionné et affiche la barre. Gère aussi le raccourci clavier et l'appui long.
final class SelectionMonitor {
    private let panel: PanelController
    private var monitors: [Any] = []
    private var mouseDownLocation: NSPoint = .zero
    private var mouseDownTime = Date.distantPast
    private var detectionTask: Task<Void, Never>?

    /// Apps où la copie de secours (⌘C) n'a pas de sens (ex. Finder copierait des fichiers).
    private let copyFallbackExcluded: Set<String> = ["com.apple.finder", "com.apple.dock"]
    private let ownPID = ProcessInfo.processInfo.processIdentifier

    init(panel: PanelController) {
        self.panel = panel
    }

    func start() {
        guard monitors.isEmpty else { return }
        add([.leftMouseDown]) { [weak self] _ in self?.mouseDown() }
        add([.leftMouseUp]) { [weak self] event in self?.mouseUp(event) }
        add([.mouseMoved]) { [weak self] _ in self?.mouseMoved() }
        add([.keyDown, .scrollWheel, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            guard let self, Date() > TextInjector.ignoreEventsUntil else { return }
            panel.hide()
        }
        HotkeyManager.shared.onPress = { [weak self] in self?.summon() }
        HotkeyManager.shared.reload()
    }

    /// À appeler quand la permission d'accessibilité vient d'être accordée.
    func restart() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        start()
    }

    private func add(_ mask: NSEvent.EventTypeMask, handler: @escaping (NSEvent) -> Void) {
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: handler) {
            monitors.append(monitor)
        }
    }

    // MARK: - Souris

    private func mouseDown() {
        mouseDownLocation = NSEvent.mouseLocation
        mouseDownTime = Date()
        detectionTask?.cancel()
        panel.hide()
    }

    private func mouseUp(_ event: NSEvent) {
        guard Prefs.isEnabled, Accessibility.isTrusted else { return }
        let flags = event.modifierFlags
        // ⌘ maintenu pendant la sélection : pas de barre cette fois.
        guard !flags.contains(.command) else { return }

        let location = NSEvent.mouseLocation
        let dragged = hypot(location.x - mouseDownLocation.x, location.y - mouseDownLocation.y) > 6
        let multiClick = event.clickCount >= 2
        let shiftClick = flags.contains(.shift) && event.clickCount == 1
        let longPress = !dragged && event.clickCount == 1 && !shiftClick
            && Date().timeIntervalSince(mouseDownTime) >= 0.5 && Prefs.useLongPressPaste
        guard dragged || multiClick || shiftClick || longPress else { return }

        let frontApp = NSWorkspace.shared.frontmostApplication
        guard frontApp?.processIdentifier != ownPID else { return }
        let bundleID = frontApp?.bundleIdentifier ?? ""
        guard !Prefs.excluded.contains(bundleID) else { return }

        let anchor = Self.pointerAnchor(location)
        detectionTask?.cancel()
        detectionTask = Task {
            // Laisse l'app cible finir de mettre à jour sa sélection.
            try? await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }

            if let selection = SelectionReader.readViaAccessibility() {
                panel.show(selection, anchor: anchor, keyboard: false)
                return
            }

            if longPress {
                // Appui long sans sélection : barre réduite à « Coller » (si le champ est modifiable).
                let editability = SelectionReader.focusedEditability()
                guard editability == .yes else { return }
                panel.show(Selection(text: "", editability: editability), anchor: anchor, keyboard: false)
                return
            }

            guard Prefs.useCopyFallback, !copyFallbackExcluded.contains(bundleID),
                  let text = await SelectionReader.readViaCopy(), !Task.isCancelled
            else { return }
            let selection = Selection(text: text, editability: SelectionReader.focusedEditability())
            panel.show(selection, anchor: anchor, keyboard: false)
        }
    }

    /// Masque la barre quand le curseur s'en éloigne (sauf pendant un traitement ou au clavier).
    private func mouseMoved() {
        guard let frame = panel.visibleFrame, panel.canHideOnMouseAway else { return }
        let point = NSEvent.mouseLocation
        let dx = max(frame.minX - point.x, 0, point.x - frame.maxX)
        let dy = max(frame.minY - point.y, 0, point.y - frame.maxY)
        if hypot(dx, dy) > 160 { panel.hide() }
    }

    // MARK: - Raccourci clavier

    /// Affiche la barre pour la sélection actuelle (ou « Coller » seul s'il n'y en a pas), pilotable au clavier.
    private func summon() {
        guard Accessibility.isTrusted else {
            Accessibility.prompt()
            return
        }
        let frontApp = NSWorkspace.shared.frontmostApplication
        guard frontApp?.processIdentifier != ownPID else { return }
        let bundleID = frontApp?.bundleIdentifier ?? ""

        detectionTask?.cancel()
        detectionTask = Task {
            var selection = SelectionReader.readViaAccessibility()
            if selection == nil, Prefs.useCopyFallback, !copyFallbackExcluded.contains(bundleID),
               let text = await SelectionReader.readViaCopy()
            {
                selection = Selection(text: text, editability: SelectionReader.focusedEditability())
            }
            guard !Task.isCancelled else { return }
            let final = selection ?? Selection(text: "", editability: SelectionReader.focusedEditability())
            let anchor = SelectionReader.selectionBounds() ?? Self.pointerAnchor(NSEvent.mouseLocation)
            if !panel.show(final, anchor: anchor, keyboard: true) { NSSound.beep() }
        }
    }

    /// Zone autour du curseur (la ligne de texte qu'on vient de sélectionner).
    private static func pointerAnchor(_ point: NSPoint) -> NSRect {
        NSRect(x: point.x, y: point.y - 16, width: 0, height: 22)
    }
}
