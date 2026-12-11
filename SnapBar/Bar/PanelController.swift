import AppKit
import SwiftUI

/// Fenêtre flottante qui ne vole jamais le focus : l'app où tu as sélectionné le texte reste active,
/// ce qui permet ensuite de coller / remplacer directement dedans.
final class SnapPanel: NSPanel {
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

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Vue SwiftUI qui réagit dès le premier clic, même si SnapBar n'est pas l'app active.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
}

/// Affiche, place et masque la barre.
final class PanelController {
    let model = BarModel()
    private let panel = SnapPanel()
    private var anchor: NSPoint = .zero
    private var hosting: FirstClickHostingView<AnyView>!
    private var appObserver: NSObjectProtocol?

    init() {
        let root = BarRootView(model: model) { [weak self] size in
            self?.fit(to: size)
        }
        hosting = FirstClickHostingView(rootView: AnyView(root))
        hosting.sizingOptions = []
        panel.contentView = hosting

        model.requestHide = { [weak self] in self?.hide() }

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

    var isVisible: Bool { panel.isVisible }

    func show(_ selection: Selection, near point: NSPoint) {
        model.reset(with: selection)
        anchor = point

        hosting.layoutSubtreeIfNeeded()
        let size = hosting.fittingSize
        let target = frame(for: size)

        // Petite animation d'apparition : fondu + léger glissement vers le haut.
        panel.alphaValue = 0
        panel.setFrame(target.offsetBy(dx: 0, dy: -6), display: true)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(target, display: true)
        }
    }

    func hide() {
        model.cancel()
        guard panel.isVisible else { return }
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

    /// Debug : enregistre l'apparence actuelle de la barre en PNG (le flou est remplacé par un fond sombre).
    func snapshot(to url: URL) {
        hosting.layoutSubtreeIfNeeded()
        let bounds = hosting.bounds
        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        hosting.cacheDisplay(in: bounds, to: rep)
        let image = NSImage(size: NSSize(width: bounds.width + 40, height: bounds.height + 40))
        image.lockFocus()
        NSColor(white: 0.18, alpha: 1).setFill()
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
        panel.setFrame(frame(for: size), display: true)
    }

    /// Centre la barre au-dessus du point de sélection, sans dépasser de l'écran.
    private func frame(for size: CGSize) -> NSRect {
        let screen = NSScreen.screens.first { NSMouseInRect(anchor, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 8

        var x = anchor.x - size.width / 2
        var y = anchor.y + 14
        if y + size.height > visible.maxY - margin {
            y = anchor.y - size.height - 24 // pas de place au-dessus : en dessous
        }
        x = min(max(x, visible.minX + margin), visible.maxX - size.width - margin)
        y = min(max(y, visible.minY + margin), visible.maxY - size.height - margin)
        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }
}
