import AppKit

/// Icône de SnapBar dans la barre des menus : la petite barre d'actions flottante,
/// avec une étincelle pour l'IA. Image « modèle » : macOS la colore en noir ou blanc selon le thème.
enum MenuBarIcon {
    static func image(enabled: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 22, height: 16), flipped: false) { _ in
            draw(alpha: enabled ? 1 : 0.4)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "SnapBar"
        return image
    }

    private static func draw(alpha: CGFloat) {
        let color = NSColor.black.withAlphaComponent(alpha)

        // La barre (contour arrondi) avec une petite pointe vers le texte sélectionné.
        let bar = NSBezierPath()
        let left: CGFloat = 1.75, right: CGFloat = 16.25, bottom: CGFloat = 4, top: CGFloat = 12.75, radius: CGFloat = 3.25
        bar.move(to: NSPoint(x: left + radius, y: bottom))
        bar.line(to: NSPoint(x: 6.75, y: bottom))
        bar.line(to: NSPoint(x: 9, y: 1.25))
        bar.line(to: NSPoint(x: 11.25, y: bottom))
        bar.appendArc(from: NSPoint(x: right, y: bottom), to: NSPoint(x: right, y: top), radius: radius)
        bar.appendArc(from: NSPoint(x: right, y: top), to: NSPoint(x: left, y: top), radius: radius)
        bar.appendArc(from: NSPoint(x: left, y: top), to: NSPoint(x: left, y: bottom), radius: radius)
        bar.appendArc(from: NSPoint(x: left, y: bottom), to: NSPoint(x: right, y: bottom), radius: radius)
        bar.close()
        bar.lineWidth = 1.5
        bar.lineJoinStyle = .round
        color.setStroke()
        bar.stroke()

        // Trois boutons dans la barre.
        color.setFill()
        for x in [5.5, 9.0, 12.5] {
            NSBezierPath(ovalIn: NSRect(x: x - 1.1, y: 7.25, width: 2.2, height: 2.2)).fill()
        }

        // Étincelle IA en haut à droite, détourée pour se détacher du coin de la barre.
        let center = NSPoint(x: 17.5, y: 12)
        NSGraphicsContext.current?.compositingOperation = .clear
        NSBezierPath(ovalIn: NSRect(x: center.x - 4.4, y: center.y - 4.4, width: 8.8, height: 8.8)).fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        color.setFill()
        sparkle(center: center, radius: 3.9).fill()
    }

    /// Étoile à quatre branches aux côtés incurvés.
    private static func sparkle(center c: NSPoint, radius r: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        let tips = [NSPoint(x: c.x, y: c.y + r), NSPoint(x: c.x + r, y: c.y),
                    NSPoint(x: c.x, y: c.y - r), NSPoint(x: c.x - r, y: c.y)]
        let pinch = r * 0.18
        path.move(to: tips[0])
        for index in 1 ... 4 {
            let from = tips[index - 1], to = tips[index % 4]
            let mid = NSPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
            let control = NSPoint(x: c.x + (mid.x - c.x) * pinch / r * 2, y: c.y + (mid.y - c.y) * pinch / r * 2)
            path.curve(to: to, controlPoint1: control, controlPoint2: control)
        }
        path.close()
        return path
    }

    /// Debug : aperçu agrandi sur fond clair et sombre.
    static func exportPreview(to url: URL) {
        let scale: CGFloat = 8
        let size = NSSize(width: 22 * scale * 2 + 30, height: 16 * scale + 20)
        let preview = NSImage(size: size, flipped: false) { _ in
            for (index, dark) in [false, true].enumerated() {
                let origin = NSPoint(x: 10 + CGFloat(index) * (22 * scale + 10), y: 10)
                (dark ? NSColor(white: 0.15, alpha: 1) : NSColor(white: 0.93, alpha: 1)).setFill()
                NSRect(origin: origin, size: NSSize(width: 22 * scale, height: 16 * scale)).fill()
                guard let context = NSGraphicsContext.current?.cgContext else { continue }
                context.saveGState()
                context.translateBy(x: origin.x, y: origin.y)
                context.scaleBy(x: scale, y: scale)
                context.beginTransparencyLayer(auxiliaryInfo: nil)
                draw(alpha: 1)
                context.setBlendMode(.sourceIn)
                (dark ? NSColor.white : NSColor.black).setFill()
                context.fill(CGRect(x: 0, y: 0, width: 22, height: 16))
                context.endTransparencyLayer()
                context.restoreGState()
            }
            return true
        }
        let png = preview.tiffRepresentation
            .flatMap { NSBitmapImageRep(data: $0) }?
            .representation(using: .png, properties: [:])
        try? png?.write(to: url)
    }
}
