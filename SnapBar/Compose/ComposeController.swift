import AppKit
import SwiftUI

/// Fenêtre « Écrire » : prend le clavier sans activer SnapBar, si bien que l'app d'origine
/// reste au premier plan et que « Insérer » peut y coller directement le résultat.
final class ComposePanel: NSPanel {
    var keyHandler: ((NSEvent) -> Bool)?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 200),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .floating
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        becomesKeyOnlyIfNeeded = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            if let keyHandler, keyHandler(event) { return }
            if handleEditingShortcut(event) { return }
        }
        super.sendEvent(event)
    }

    /// ⌘C, ⌘V, ⌘X, ⌘A, ⌘Z : SnapBar n'étant pas l'app active, on les transmet nous-mêmes au champ.
    private func handleEditingShortcut(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard flags == .command || flags == [.command, .shift] else { return false }
        let selector: Selector? = switch (event.charactersIgnoringModifiers?.lowercased(), flags.contains(.shift)) {
        case ("c", false): #selector(NSText.copy(_:))
        case ("v", false): #selector(NSText.paste(_:))
        case ("x", false): #selector(NSText.cut(_:))
        case ("a", false): #selector(NSText.selectAll(_:))
        case ("z", false): Selector(("undo:"))
        case ("z", true): Selector(("redo:"))
        default: nil
        }
        guard let selector else { return false }
        return NSApp.sendAction(selector, to: nil, from: self)
    }
}

/// Ouvre, place et ferme la fenêtre « Écrire ».
final class ComposeController {
    let model = ComposeModel()
    private let panel = ComposePanel()
    private var hosting: NSHostingView<AnyView>!
    /// Le haut de la fenêtre reste fixe : elle grandit vers le bas.
    private var topEdge: CGFloat = 0
    private var resignObserver: NSObjectProtocol?
    /// App où renvoyer le texte (celle qui était au premier plan à l'ouverture).
    private var target: NSRunningApplication?

    private let width: CGFloat = 640

    init() {
        let root = ComposeRootView(model: model) { [weak self] size in self?.fit(to: size) }
        hosting = NSHostingView(rootView: AnyView(root))
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.keyHandler = { [weak self] event in self?.model.handleKey(event) ?? false }
        model.close = { [weak self] in self?.hide() }
        model.insert = { [weak self] text in self?.insert(text) }

        // Clic dans une autre fenêtre : on ferme (le brouillon est gardé quelques minutes).
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: panel, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.hide() }
        }
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        if panel.isVisible { hide() } else { Task { await open() } }
    }

    func open() async {
        LocalClient.warmUp()
        let frontApp = Self.frontApp()
        let bundleID = frontApp?.bundleIdentifier ?? ""
        var selection: String?
        if UserDefaults.standard.bool(forKey: Prefs.composeUseSelection), Accessibility.isTrusted, frontApp != nil {
            selection = SelectionReader.readViaAccessibility()?.text
            // Pas de ⌘C simulé dans le Finder ni dans un bureau à distance (⌘ n'y est pas Ctrl).
            if selection == nil, Prefs.useCopyFallback, bundleID != "com.apple.finder",
               !Prefs.remoteApps.contains(bundleID)
            {
                selection = await SelectionReader.readViaCopy()
            }
        }
        target = frontApp
        model.prepare(selection: selection, appName: frontApp?.localizedName)
        show()
    }

    /// Ouvre la fenêtre avec ce texte (bouton « Écrire » de la barre).
    func open(text: String) {
        LocalClient.warmUp()
        target = Self.frontApp()
        model.prepare(selection: text, appName: target?.localizedName)
        show()
    }

    /// Ouvre la fenêtre sur l'historique des résultats (menu « Historique… »).
    func openHistory() {
        target = Self.frontApp()
        model.prepare(selection: nil, appName: target?.localizedName)
        if case .history = model.phase {} else { model.toggleHistory() }
        show()
    }

    /// Ouvre directement « Répondre » avec ce message (action « Répondre » de la barre).
    func openReply(to message: String) {
        LocalClient.warmUp()
        target = Self.frontApp()
        model.prepare(selection: nil, appName: target?.localizedName, replyTo: message)
        show()
    }

    /// Ouvre la fenêtre avec le texte lu sur l'écran (« Capturer le texte »).
    func open(captured text: String, table: [[String]]? = nil, from app: NSRunningApplication?) {
        target = app
        let extracted = Extractor.items(text: text, table: table)
        let notice = text.isEmpty
            ? String(localized: "Aucun texte trouvé dans la zone. Réessaie avec une zone plus grande ou plus nette.")
            : String(localized: "Texte lu sur l'écran : vérifie-le, puis corrige-le ou transforme-le.")
        model.prepare(selection: text, appName: app?.localizedName, notice: notice, extracted: extracted)
        show()
    }

    /// App au premier plan, sauf SnapBar elle-même.
    static func frontApp() -> NSRunningApplication? {
        let app = NSWorkspace.shared.frontmostApplication
        return app?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : app
    }

    /// Affiche la fenêtre en haut de l'écran où se trouve la souris, comme Spotlight.
    func show() {
        applyAppearance()
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        topEdge = visible.maxY - visible.height * 0.2

        hosting.layoutSubtreeIfNeeded()
        let size = hosting.fittingSize
        let frame = NSRect(x: (visible.midX - width / 2).rounded(), y: topEdge - size.height,
                           width: width, height: size.height)
        panel.alphaValue = 0
        panel.setFrame(frame.offsetBy(dx: 0, dy: 8), display: true)
        panel.orderFrontRegardless()
        panel.makeKey()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        }
        focusEditor()
    }

    func hide() {
        guard panel.isVisible else { return }
        model.didClose()
        panel.orderOut(nil)
    }

    /// Ferme la fenêtre puis colle le texte dans l'app d'origine (qui a retrouvé le clavier).
    /// Ferme la fenêtre, revient à l'app d'origine et y envoie le texte :
    /// collage classique, ⌃V dans un bureau à distance, ou frappe touche par touche si choisi.
    private func insert(_ text: String) {
        hide()
        let target = target
        Task {
            if let target, !target.isActive {
                target.activate()
                try? await Task.sleep(for: .milliseconds(250))
            }
            try? await Task.sleep(for: .milliseconds(120))
            let isRemote = Prefs.remoteApps.contains(target?.bundleIdentifier ?? "")
            if isRemote, Prefs.typeInRemoteApps {
                await KeyTyper.type(text)
            } else if isRemote {
                TextInjector.pasteInRemoteApp(text)
            } else {
                TextInjector.replaceSelection(with: text)
            }
        }
    }

    /// Place le curseur dans le champ de saisie.
    private func focusEditor() {
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            var views: [NSTextView] = []
            Self.collectTextViews(in: hosting, into: &views)
            // Répondre avec un message déjà là : le curseur va dans « Ce que tu veux répondre » (2e champ).
            let wantsNote = model.mode == .reply
                && !model.replyMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if let textView = wantsNote ? views.last : views.first {
                panel.makeFirstResponder(textView)
                textView.setSelectedRange(NSRange(location: (textView.string as NSString).length, length: 0))
            }
        }
    }

    private static func collectTextViews(in view: NSView, into views: inout [NSTextView]) {
        if let textView = view as? NSTextView, textView.isEditable { views.append(textView) }
        for subview in view.subviews { collectTextViews(in: subview, into: &views) }
    }

    private func fit(to size: CGSize) {
        guard panel.isVisible, size.height > 1 else { return }
        let current = panel.frame
        guard abs(current.height - size.height) > 0.5 else { return }
        panel.setFrame(NSRect(x: current.minX, y: current.maxY - size.height, width: width, height: size.height),
                       display: true)
    }

    private func applyAppearance() {
        switch Prefs.string(Prefs.theme, default: "dark") {
        case "light": panel.appearance = NSAppearance(named: .aqua)
        case "dark": panel.appearance = NSAppearance(named: .darkAqua)
        default: panel.appearance = nil
        }
    }

    /// Debug : enregistre l'apparence actuelle en PNG (fond transparent).
    func snapshot(to url: URL) {
        hosting.layoutSubtreeIfNeeded()
        let bounds = hosting.bounds
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        hosting.cacheDisplay(in: bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
