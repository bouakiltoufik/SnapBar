import AppKit

// Icône d'app SnapBar 1024×1024 : carré arrondi en dégradé, texte surligné + étincelle en blanc.
// Usage : swift scripts/make-app-icon.swift icone.png (puis redimensionner avec sips dans Assets.xcassets/AppIcon.appiconset).
let out = CommandLine.arguments[1]
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S), flipped: false) { _ in
    let ctx = NSGraphicsContext.current!.cgContext
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    // Ombre portée douce
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    NSColor.black.setFill(); shape.fill()
    ctx.restoreGState()
    // Dégradé violet → rose → orange
    ctx.saveGState(); shape.addClip()
    NSGradient(colors: [NSColor(red: 0.42, green: 0.30, blue: 0.98, alpha: 1),
                        NSColor(red: 0.80, green: 0.33, blue: 0.86, alpha: 1),
                        NSColor(red: 1.00, green: 0.50, blue: 0.55, alpha: 1),
                        NSColor(red: 1.00, green: 0.72, blue: 0.40, alpha: 1)],
               atLocations: [0, 0.45, 0.78, 1], colorSpace: .sRGB)!.draw(in: body, angle: -55)
    // Reflet en haut
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.22), NSColor.white.withAlphaComponent(0)])!
        .draw(in: NSRect(x: body.minX, y: body.midY, width: body.width, height: body.height / 2), angle: -90)
    ctx.restoreGState()
    // Liseré
    NSColor.white.withAlphaComponent(0.18).setStroke(); shape.lineWidth = 3; shape.stroke()

    // Glyphe (même dessin que l'icône de barre des menus, zone 22×16 → échelle 30)
    let k: CGFloat = 30, ox: CGFloat = 512 - 11 * k + 10, oy: CGFloat = 512 - 8 * k - 6
    func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect { NSRect(x: ox + x * k, y: oy + y * k, width: w * k, height: h * k) }
    func sparkle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> NSBezierPath {
        let c = NSPoint(x: ox + cx * k, y: oy + cy * k), r = r * k
        let tips = [NSPoint(x: c.x, y: c.y + r), NSPoint(x: c.x + r, y: c.y), NSPoint(x: c.x, y: c.y - r), NSPoint(x: c.x - r, y: c.y)]
        let p = NSBezierPath(); p.move(to: tips[0])
        for i in 1 ... 4 { let f = tips[i - 1], t = tips[i % 4]
            let m = NSPoint(x: (f.x + t.x) / 2, y: (f.y + t.y) / 2), cp = NSPoint(x: c.x + (m.x - c.x) * 0.36, y: c.y + (m.y - c.y) * 0.36)
            p.curve(to: t, controlPoint1: cp, controlPoint2: cp)
        }
        p.close(); return p
    }
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: NSColor(red: 0.25, green: 0.1, blue: 0.5, alpha: 0.45).cgColor)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    NSColor.white.setFill()
    NSBezierPath(roundedRect: R(1.5, 6.5, 13, 6.75), xRadius: 1.75 * k, yRadius: 1.75 * k).fill()
    NSBezierPath(roundedRect: R(1.5, 2.4, 8.5, 1.6), xRadius: 0.8 * k, yRadius: 0.8 * k).fill()
    // ligne de texte dans le surlignage : creusée
    NSGraphicsContext.current!.compositingOperation = .clear
    NSBezierPath(roundedRect: R(3.75, 9.2, 8.5, 1.4), xRadius: 0.7 * k, yRadius: 0.7 * k).fill()
    let gap: CGFloat = 4.8
    NSBezierPath(ovalIn: R(18 - gap, 11 - gap, gap * 2, gap * 2)).fill()
    NSGraphicsContext.current!.compositingOperation = .sourceOver
    sparkle(18, 11, 3.9).fill()
    sparkle(15, 3.3, 1.6).fill()
    ctx.endTransparencyLayer()
    ctx.restoreGState()
    return true
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
img.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
