import AppKit
import SwiftUI

/// Fenêtre flottante qui ne vole pas le focus : l'app où tu as sélectionné le texte reste active,
/// ce qui permet ensuite de coller / remplacer directement dedans.
/// Appelée par le raccourci clavier, elle prend le clavier le temps de choisir une action.
final class SnapPanel: NSPanel {
    var allowsKey = false
    var keyHandler: ((NSEvent) -> Bool)?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 10, height: 10),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isMovable = false
        becomesKeyOnlyIfNeeded = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, let keyHandler, keyHandler(event) { return }
        super.sendEvent(event)
    }
}

/// Vue SwiftUI qui réagit dès le premier clic, même si SnapBar n'est pas l'app active.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
}

/// Affiche, place et masque la barre.
final class PanelController {
    let model = BarModel()
    private let panel = SnapPanel()
    private var anchor: NSRect = .zero
    private var hosting: FirstClickHostingView<AnyView>!
    private var appObserver: NSObjectProtocol?

    init() {
        let root = BarRootView(model: model) { [weak self] size in
            self?.fit(to: size)
        }
        hosting = FirstClickHostingView(rootView: AnyView(root))
        hosting.sizingOptions = []
        panel.contentView = hosting

        model.hideAnimated = { [weak self] in self?.hide() }
        model.hideNow = { [weak self] in self?.hideNow() }
        model.releaseKeyboard = { [weak self] in self?.releaseKeyboard() }
        panel.keyHandler = { [weak self] event in self?.handleKey(event) ?? false }

        // Masque la barre si l'utilisateur change d'app.
        appObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let isSelf = app?.processIdentifier == ProcessInfo.processInfo.processIdentifier
            MainActor.assumeIsolated {
                if !isSelf { self?.hide() }
            }
        }
    }

    var visibleFrame: NSRect? { panel.isVisible && panel.alphaValue > 0 ? panel.frame : nil }

    /// Vrai si on peut masquer la barre quand la souris s'éloigne.
    var canHideOnMouseAway: Bool {
        guard !model.keyboardActive else { return false }
        switch model.mode {
        // Une fois le panneau IA ou un résultat ouvert, la barre reste jusqu'à un clic ailleurs ou esc.
        case .actions, .message: return true
        default: return false
        }
    }

    /// Affiche la barre. Retourne faux s'il n'y a aucune action à proposer.
    @discardableResult
    func show(_ selection: Selection, anchor: NSRect, keyboard: Bool) -> Bool {
        model.reset(with: selection, keyboard: keyboard)
        guard !model.barItems.isEmpty else {
            hideNow()
            return false
        }
        if model.hasSelection { LocalClient.warmUp() }
        self.anchor = anchor
        applyAppearance()

        hosting.layoutSubtreeIfNeeded()
        let target = frame(for: hosting.fittingSize)

        // Petite animation d'apparition : fondu + léger glissement.
        panel.alphaValue = 0
        panel.setFrame(target.offsetBy(dx: 0, dy: Prefs.barBelow ? 6 : -6), display: true)
        panel.allowsKey = keyboard
        panel.orderFrontRegardless()
        if keyboard { panel.makeKey() }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(target, display: true)
        }
        return true
    }

    func hide() {
        model.cancel()
        guard panel.isVisible else { return }
        // Si la barre a le clavier, on le rend tout de suite à l'app.
        if panel.isKeyWindow || panel.allowsKey {
            hideNow()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.panel.alphaValue == 0 else { return }
                self.panel.orderOut(nil)
            }
        }
    }

    /// Masque sans animation (avant de simuler une touche dans l'app).
    func hideNow() {
        model.cancel()
        panel.allowsKey = false
        panel.alphaValue = 0
        panel.orderOut(nil)
    }

    /// Rend le clavier à l'app cible en gardant la barre visible.
    private func releaseKeyboard() {
        guard panel.isKeyWindow || panel.allowsKey else { return }
        panel.allowsKey = false
        panel.orderOut(nil)
        panel.orderFrontRegardless()
        model.keyboardIndex = nil
    }

    /// Touches au clavier : navigation dans la barre ; toute autre touche ferme la barre
    /// et est renvoyée à l'app (comme si la barre n'avait pas été là).
    private func handleKey(_ event: NSEvent) -> Bool {
        if model.handleKey(event) { return true }
        let replay = event.cgEvent?.copy()
        hideNow()
        Task {
            try? await Task.sleep(for: .milliseconds(80))
            TextInjector.ignoreEventsUntil = Date().addingTimeInterval(0.2)
            replay?.post(tap: .cghidEventTap)
        }
        return true
    }

    /// Thème clair / sombre / automatique.
    private func applyAppearance() {
        switch Prefs.string(Prefs.theme, default: "dark") {
        case "light": panel.appearance = NSAppearance(named: .aqua)
        case "dark": panel.appearance = NSAppearance(named: .darkAqua)
        default: panel.appearance = nil
        }
    }

    /// Debug : enregistre l'apparence actuelle de la barre en PNG (le flou est remplacé par un fond uni).
    /// `background: false` : la barre seule, sur fond transparent (pour les illustrations du README).
    func snapshot(to url: URL, background: Bool = true) {
        hosting.layoutSubtreeIfNeeded()
        let bounds = hosting.bounds
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        hosting.cacheDisplay(in: bounds, to: rep)
        if !background {
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
            return
        }
        let image = NSImage(size: NSSize(width: bounds.width + 40, height: bounds.height + 40))
        image.lockFocus()
        let dark = panel.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        NSColor(white: dark ? 0.18 : 0.86, alpha: 1).setFill()
        NSRect(origin: .zero, size: image.size).fill()
        rep.draw(in: NSRect(x: 20, y: 20, width: bounds.width, height: bounds.height))
        image.unlockFocus()
        let png = image.tiffRepresentation
            .flatMap { NSBitmapImageRep(data: $0) }?
            .representation(using: .png, properties: [:])
        try? png?.write(to: url)
    }

    /// Appelé par SwiftUI quand le contenu change de taille (ex. barre → carte de résultat).
    private func fit(to size: CGSize) {
        guard panel.isVisible, size.width > 1, size.height > 1 else { return }
        let current = panel.frame
        guard abs(current.width - size.width) > 0.5 || abs(current.height - size.height) > 0.5 else { return }
        // Changement provoqué par un clic dans la barre (ex. bouton « IA ») : le nouveau contenu
        // s'ouvre sous la souris, pour qu'elle reste dessus.
        let mouse = NSEvent.mouseLocation
        let centerX = NSMouseInRect(mouse, current, false) ? mouse.x : nil
        panel.setFrame(frame(for: size, centerX: centerX), display: true)
    }

    /// Place la barre au-dessus (ou en dessous) de la sélection, sans dépasser de l'écran.
    private func frame(for size: CGSize, centerX: CGFloat? = nil) -> NSRect {
        let center = NSPoint(x: anchor.midX, y: anchor.midY)
        let screen = NSScreen.screens.first { NSMouseInRect(center, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 8
        let gap: CGFloat = 8

        let above = anchor.maxY + gap
        let below = anchor.minY - size.height - gap
        var y = Prefs.barBelow ? below : above
        // Pas de place du côté choisi : on passe de l'autre côté.
        if !Prefs.barBelow, y + size.height > visible.maxY - margin { y = below }
        if Prefs.barBelow, y < visible.minY + margin { y = above }

        var x = (centerX ?? anchor.midX) - size.width / 2
        x = min(max(x, visible.minX + margin), visible.maxX - size.width - margin)
        y = min(max(y, visible.minY + margin), visible.maxY - size.height - margin)
        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }
}
