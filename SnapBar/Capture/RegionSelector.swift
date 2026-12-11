import AppKit

/// Sélection d'une zone de l'écran : voile sombre, croix, rectangle tracé à la souris, esc pour annuler.
/// Une fenêtre par écran ; elles ne rendent pas SnapBar active (l'app d'origine garde le premier plan).
final class RegionSelector {
    private var windows: [OverlayWindow] = []
    private var continuation: CheckedContinuation<CGRect?, Never>?

    /// Renvoie la zone choisie (coordonnées globales de l'écran, origine en bas à gauche) ou nil si annulé.
    func select() async -> (CGRect, NSScreen)? {
        let rect: CGRect? = await withCheckedContinuation { continuation in
            self.continuation = continuation
            for screen in NSScreen.screens {
                let window = OverlayWindow(screen: screen) { [weak self] rect in self?.finish(rect) }
                window.orderFrontRegardless()
                windows.append(window)
            }
            let mouse = NSEvent.mouseLocation
            let current = windows.first { NSMouseInRect(mouse, $0.frame, false) } ?? windows.first
            current?.makeKey()
            NSCursor.crosshair.push()
        }
        guard let rect else { return nil }
        let center = NSPoint(x: rect.midX, y: rect.midY)
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(center, $0.frame, false) }) ?? NSScreen.main
        else { return nil }
        return (rect, screen)
    }

    private func finish(_ rect: CGRect?) {
        NSCursor.pop()
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        continuation?.resume(returning: rect)
        continuation = nil
    }
}

private final class OverlayWindow: NSPanel {
    init(screen: NSScreen, onFinish: @escaping (CGRect?) -> Void) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        level = .screenSaver
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        animationBehavior = .none
        setFrame(screen.frame, display: false)
        contentView = OverlayView(frame: NSRect(origin: .zero, size: screen.frame.size)) { [weak self] local in
            guard let self else { return }
            onFinish(local.map { $0.offsetBy(dx: self.frame.minX, dy: self.frame.minY) })
        }
    }

    override var canBecomeKey: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { (contentView as? OverlayView)?.cancel() } else { super.keyDown(with: event) }
    }
}

private final class OverlayView: NSView {
    private let onFinish: (CGRect?) -> Void
    private var start: NSPoint?
    private var current: NSPoint?
    private var done = false

    init(frame: NSRect, onFinish: @escaping (CGRect?) -> Void) {
        self.onFinish = onFinish
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    private var selection: NSRect? {
        guard let start, let current else { return nil }
        return NSRect(x: min(start.x, current.x), y: min(start.y, current.y),
                      width: abs(current.x - start.x), height: abs(current.y - start.y))
    }

    func cancel() {
        guard !done else { return }
        done = true
        onFinish(nil)
    }

    override func mouseDown(with event: NSEvent) {
        start = convert(event.locationInWindow, from: nil)
        current = start
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        current = NSPoint(x: min(max(point.x, 0), bounds.maxX), y: min(max(point.y, 0), bounds.maxY))
        needsDisplay = true
    }

    override func mouseUp(with _: NSEvent) {
        guard !done else { return }
        done = true
        if let selection, selection.width > 6, selection.height > 6 {
            onFinish(selection)
        } else {
            onFinish(nil)
        }
    }

    override func rightMouseDown(with _: NSEvent) { cancel() }

    override func draw(_: NSRect) {
        // Voile sombre, avec un « trou » sur la zone choisie.
        let veil = NSBezierPath(rect: bounds)
        if let selection { veil.append(NSBezierPath(rect: selection).reversed) }
        NSColor.black.withAlphaComponent(0.32).setFill()
        veil.fill()

        if let selection {
            let border = NSBezierPath(roundedRect: selection, xRadius: 3, yRadius: 3)
            border.lineWidth = 1.5
            NSColor.white.withAlphaComponent(0.95).setStroke()
            border.stroke()
            drawBadge("\(Int(selection.width)) × \(Int(selection.height))",
                      at: NSPoint(x: selection.minX, y: selection.minY - 26))
        } else {
            let hint = String(localized: "Entoure le texte à lire  ·  esc pour annuler")
            let size = (hint as NSString).size(withAttributes: Self.badgeAttributes)
            drawBadge(hint, at: NSPoint(x: bounds.midX - size.width / 2 - 10, y: bounds.maxY - 120))
        }
    }

    private static let badgeAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
        .foregroundColor: NSColor.white,
    ]

    private func drawBadge(_ text: String, at origin: NSPoint) {
        let size = (text as NSString).size(withAttributes: Self.badgeAttributes)
        var rect = NSRect(x: origin.x, y: origin.y, width: size.width + 20, height: size.height + 10)
        rect.origin.y = max(rect.origin.y, 4)
        NSColor.black.withAlphaComponent(0.7).setFill()
        NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2).fill()
        (text as NSString).draw(at: NSPoint(x: rect.minX + 10, y: rect.minY + 5), withAttributes: Self.badgeAttributes)
    }
}
