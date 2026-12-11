import AppKit

/// Les dessins possibles pour l'icône de SnapBar dans la barre des menus.
enum MenuBarIconStyle: String, CaseIterable, Identifiable {
    case selection, bubble, cursor, pill, brackets, wand, monogram

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bubble: String(localized: "Barre flottante")
        case .cursor: String(localized: "Curseur magique")
        case .selection: String(localized: "Texte sélectionné")
        case .pill: String(localized: "Barre pleine")
        case .brackets: String(localized: "Crochets")
        case .wand: String(localized: "Baguette")
        case .monogram: String(localized: "Monogramme S")
        }
    }
}

/// Icône de SnapBar dans la barre des menus. Image « modèle » : macOS la colore en noir ou blanc
/// selon le thème, comme les icônes d'Apple. Plus pâle quand SnapBar est en pause.
enum MenuBarIcon {
    static let size = NSSize(width: 22, height: 16)

    static func image(style: MenuBarIconStyle, enabled: Bool) -> NSImage {
        let image = NSImage(size: size, flipped: false) { _ in
            draw(style, color: NSColor.black.withAlphaComponent(enabled ? 1 : 0.4))
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "SnapBar"
        return image
    }

    // MARK: - Dessins (coordonnées en points, origine en bas à gauche, zone 22 × 16)

    private static func draw(_ style: MenuBarIconStyle, color: NSColor) {
        color.setFill()
        color.setStroke()
        switch style {
        case .bubble: drawBubble(filled: false, color: color)
        case .pill: drawBubble(filled: true, color: color)
        case .cursor: drawCursor()
        case .selection: drawSelection()
        case .brackets: drawBrackets()
        case .wand: drawWand()
        case .monogram: drawMonogram(color: color)
        }
    }

    /// La petite barre d'actions (contour ou pleine) avec sa pointe et une étincelle.
    private static func drawBubble(filled: Bool, color: NSColor) {
        let left: CGFloat = 1.75, right: CGFloat = 16.25, bottom: CGFloat = 4, top: CGFloat = 12.75
        let radius: CGFloat = filled ? 4 : 3.25
        let bar = NSBezierPath()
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
        let dots = [5.5, 9.0, 12.5].map { NSBezierPath(ovalIn: NSRect(x: $0 - 1.1, y: 7.25, width: 2.2, height: 2.2)) }
        if filled {
            bar.fill()
            dots.forEach(knockout)
        } else {
            bar.stroke()
            dots.forEach { $0.fill() }
        }
        color.setFill()
        sparkleWithGap(center: NSPoint(x: 17.5, y: 12), radius: 3.9)
    }

    /// Curseur de texte (I) et étincelles : « sélectionne, l'IA s'occupe du reste ».
    private static func drawCursor() {
        let beam = NSBezierPath()
        beam.move(to: NSPoint(x: 4, y: 14.25))
        beam.curve(to: NSPoint(x: 6.5, y: 12.5), controlPoint1: NSPoint(x: 5.8, y: 14.25),
                   controlPoint2: NSPoint(x: 6.5, y: 13.6))
        beam.curve(to: NSPoint(x: 9, y: 14.25), controlPoint1: NSPoint(x: 6.5, y: 13.6),
                   controlPoint2: NSPoint(x: 7.2, y: 14.25))
        beam.move(to: NSPoint(x: 4, y: 1.75))
        beam.curve(to: NSPoint(x: 6.5, y: 3.5), controlPoint1: NSPoint(x: 5.8, y: 1.75),
                   controlPoint2: NSPoint(x: 6.5, y: 2.4))
        beam.curve(to: NSPoint(x: 9, y: 1.75), controlPoint1: NSPoint(x: 6.5, y: 2.4),
                   controlPoint2: NSPoint(x: 7.2, y: 1.75))
        beam.move(to: NSPoint(x: 6.5, y: 3.5))
        beam.line(to: NSPoint(x: 6.5, y: 12.5))
        beam.lineWidth = 1.5
        beam.lineCapStyle = .round
        beam.stroke()
        sparkle(center: NSPoint(x: 15.25, y: 8.5), radius: 4.7).fill()
        sparkle(center: NSPoint(x: 19.9, y: 13.9), radius: 1.9).fill()
        sparkle(center: NSPoint(x: 19.9, y: 3.2), radius: 1.5).fill()
    }

    /// Deux lignes de texte, la première surlignée, avec une étincelle.
    private static func drawSelection() {
        NSBezierPath(roundedRect: NSRect(x: 1.5, y: 6.5, width: 13, height: 6.75), xRadius: 1.75, yRadius: 1.75).fill()
        knockout(NSBezierPath(roundedRect: NSRect(x: 3.75, y: 9.2, width: 8.5, height: 1.4), xRadius: 0.7, yRadius: 0.7))
        NSBezierPath(roundedRect: NSRect(x: 1.5, y: 2.4, width: 8.5, height: 1.6), xRadius: 0.8, yRadius: 0.8).fill()
        sparkleWithGap(center: NSPoint(x: 18, y: 11), radius: 3.9)
        sparkle(center: NSPoint(x: 15, y: 3.3), radius: 1.6).fill()
    }

    /// Crochets de sélection autour d'une grande étincelle : [ ✦ ].
    private static func drawBrackets() {
        let brackets = NSBezierPath()
        brackets.move(to: NSPoint(x: 5.25, y: 14.25))
        brackets.line(to: NSPoint(x: 2.5, y: 14.25))
        brackets.line(to: NSPoint(x: 2.5, y: 1.75))
        brackets.line(to: NSPoint(x: 5.25, y: 1.75))
        brackets.move(to: NSPoint(x: 16.75, y: 14.25))
        brackets.line(to: NSPoint(x: 19.5, y: 14.25))
        brackets.line(to: NSPoint(x: 19.5, y: 1.75))
        brackets.line(to: NSPoint(x: 16.75, y: 1.75))
        brackets.lineWidth = 1.5
        brackets.lineCapStyle = .round
        brackets.lineJoinStyle = .round
        brackets.stroke()
        sparkle(center: NSPoint(x: 10.5, y: 7.5), radius: 5).fill()
        sparkle(center: NSPoint(x: 14.6, y: 12.4), radius: 1.6).fill()
    }

    /// Baguette magique et étincelles.
    private static func drawWand() {
        let stick = NSBezierPath()
        stick.move(to: NSPoint(x: 2.5, y: 2.5))
        stick.line(to: NSPoint(x: 12.25, y: 12.25))
        stick.lineWidth = 2.2
        stick.lineCapStyle = .round
        stick.stroke()
        sparkleWithGap(center: NSPoint(x: 15.75, y: 11.75), radius: 4)
        sparkle(center: NSPoint(x: 20, y: 5.5), radius: 1.8).fill()
        sparkle(center: NSPoint(x: 8.25, y: 14.2), radius: 1.5).fill()
    }

    /// Un « S » arrondi dans un carré, avec une étincelle au coin.
    private static func drawMonogram(color: NSColor) {
        let square = NSBezierPath(roundedRect: NSRect(x: 2, y: 1.5, width: 13.25, height: 13.25), xRadius: 4, yRadius: 4)
        square.lineWidth = 1.5
        square.stroke()
        let base = NSFont.systemFont(ofSize: 10.5, weight: .heavy)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 10.5) } ?? base
        let letter = NSAttributedString(string: "S", attributes: [.font: font, .foregroundColor: color])
        let textSize = letter.size()
        letter.draw(at: NSPoint(x: 8.625 - textSize.width / 2, y: 8.125 - textSize.height / 2))
        color.setFill()
        sparkleWithGap(center: NSPoint(x: 17.25, y: 12.25), radius: 3.7)
    }

    // MARK: - Outils de dessin

    /// Efface une forme (pour détacher deux éléments qui se touchent).
    private static func knockout(_ path: NSBezierPath) {
        NSGraphicsContext.current?.compositingOperation = .clear
        path.fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
    }

    /// Étincelle avec une petite marge vide autour, pour qu'elle se détache du reste.
    private static func sparkleWithGap(center: NSPoint, radius: CGFloat) {
        let gap = radius + 0.9
        knockout(NSBezierPath(ovalIn: NSRect(x: center.x - gap, y: center.y - gap, width: gap * 2, height: gap * 2)))
        sparkle(center: center, radius: radius).fill()
    }

    /// Étoile à quatre branches aux côtés incurvés.
    private static func sparkle(center c: NSPoint, radius r: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        let tips = [NSPoint(x: c.x, y: c.y + r), NSPoint(x: c.x + r, y: c.y),
                    NSPoint(x: c.x, y: c.y - r), NSPoint(x: c.x - r, y: c.y)]
        path.move(to: tips[0])
        for index in 1 ... 4 {
            let from = tips[index - 1], to = tips[index % 4]
            let mid = NSPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
            let control = NSPoint(x: c.x + (mid.x - c.x) * 0.36, y: c.y + (mid.y - c.y) * 0.36)
            path.curve(to: to, controlPoint1: control, controlPoint2: control)
        }
        path.close()
        return path
    }

    // MARK: - Aperçu (debug)

    /// Planche de comparaison : chaque style en grand et en taille réelle, sur barre claire et sombre.
    static func exportPreview(to url: URL) {
        let styles = MenuBarIconStyle.allCases
        let rowHeight: CGFloat = 100, labelWidth: CGFloat = 190
        let canvas = NSSize(width: labelWidth + 4 * 140 + 20, height: CGFloat(styles.count) * rowHeight + 50)
        let sheet = NSImage(size: canvas, flipped: false) { rect in
            NSColor(white: 0.97, alpha: 1).setFill()
            rect.fill()
            let headers = ["Grand · clair", "Grand · sombre", "Taille réelle · clair", "Taille réelle · sombre"]
            for (column, header) in headers.enumerated() {
                text(header, at: NSPoint(x: labelWidth + CGFloat(column) * 140, y: canvas.height - 30), size: 11)
            }
            for (row, style) in styles.enumerated() {
                let y = canvas.height - 50 - CGFloat(row + 1) * rowHeight + 10
                text("\(row + 1) · \(style.title)", at: NSPoint(x: 16, y: y + 36), size: 14, bold: true)
                for (column, dark) in [false, true, false, true].enumerated() {
                    let cell = NSRect(x: labelWidth + CGFloat(column) * 140, y: y, width: 130, height: 84)
                    (dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.9, alpha: 1)).setFill()
                    NSBezierPath(roundedRect: cell, xRadius: 10, yRadius: 10).fill()
                    let scale: CGFloat = column < 2 ? 4.5 : 2 // la taille réelle est montrée en Retina (×2)
                    let origin = NSPoint(x: cell.midX - size.width * scale / 2, y: cell.midY - size.height * scale / 2)
                    drawTinted(style, at: origin, scale: scale, color: dark ? .white : .black)
                }
            }
            return true
        }
        let png = sheet.tiffRepresentation
            .flatMap { NSBitmapImageRep(data: $0) }?
            .representation(using: .png, properties: [:])
        try? png?.write(to: url)
    }

    private static func drawTinted(_ style: MenuBarIconStyle, at origin: NSPoint, scale: CGFloat, color: NSColor) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.translateBy(x: origin.x, y: origin.y)
        context.scaleBy(x: scale, y: scale)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        draw(style, color: .black)
        context.setBlendMode(.sourceIn)
        color.setFill()
        context.fill(CGRect(origin: .zero, size: size))
        context.endTransparencyLayer()
        context.restoreGState()
    }

    private static func text(_ string: String, at point: NSPoint, size: CGFloat, bold: Bool = false) {
        let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        (string as NSString).draw(at: point, withAttributes: [.font: font, .foregroundColor: NSColor.darkGray])
    }
}
