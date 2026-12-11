import AppKit

/// Surveille la souris dans toutes les apps : après une sélection (glisser ou double-clic),
/// lit le texte sélectionné et affiche la barre d'actions.
final class SelectionMonitor {
    private let panel: PanelController
    private var monitors: [Any] = []
    private var mouseDownLocation: NSPoint = .zero
    private var detectionTask: Task<Void, Never>?

    /// Apps où la copie de secours (⌘C) n'a pas de sens (ex. Finder copierait des fichiers).
    private let copyFallbackExcluded: Set<String> = ["com.apple.finder", "com.apple.dock"]

    init(panel: PanelController) {
        self.panel = panel
    }

    func start() {
        guard monitors.isEmpty else { return }
        add([.leftMouseDown]) { [weak self] _ in self?.mouseDown() }
        add([.leftMouseUp]) { [weak self] event in self?.mouseUp(event) }
        add([.keyDown, .scrollWheel, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            guard let self, Date() > TextInjector.ignoreEventsUntil else { return }
            panel.hide()
        }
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

    private func mouseDown() {
        mouseDownLocation = NSEvent.mouseLocation
        detectionTask?.cancel()
        panel.hide()
    }

    private func mouseUp(_ event: NSEvent) {
        guard Prefs.isEnabled, Accessibility.isTrusted else { return }
        let location = NSEvent.mouseLocation
        let dragged = hypot(location.x - mouseDownLocation.x, location.y - mouseDownLocation.y) > 6
        let multiClick = event.clickCount >= 2
        guard dragged || multiClick else { return }

        let frontApp = NSWorkspace.shared.frontmostApplication
        guard frontApp?.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }

        detectionTask?.cancel()
        detectionTask = Task {
            // Laisse l'app cible finir de mettre à jour sa sélection.
            try? await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }

            if let selection = SelectionReader.readViaAccessibility() {
                panel.show(selection, near: location)
                return
            }

            let bundleID = frontApp?.bundleIdentifier ?? ""
            guard Prefs.useCopyFallback, !copyFallbackExcluded.contains(bundleID),
                  let text = await SelectionReader.readViaCopy(), !Task.isCancelled
            else { return }
            panel.show(Selection(text: text, isEditable: SelectionReader.focusedElementIsEditable()), near: location)
        }
    }
}
