import AppKit

// Compose les images du README à partir des captures de SnapBar (`-SnapBarSnapshots`).
// Usage : swift scripts/make-readme-images.swift <captures> <dossier de sortie> <fr|en>
// Captures : open -W build/Build/Products/Debug/SnapBar.app --args -AppleLanguages "(en)" \
//            -AppleLocale en_US -SnapBarSnapshots <captures>

let args = CommandLine.arguments
let src = args[1], out = args[2], english = args[3] == "en"
let iconPath = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("../docs/images/icon.png").path

func tr(_ fr: String, _ en: String) -> String { english ? en : fr }
func load(_ name: String) -> NSImage { NSImage(contentsOfFile: "\(src)/\(name).png")! }
func pixels(_ image: NSImage) -> NSSize {
    let rep = image.representations[0]
    return NSSize(width: rep.pixelsWide, height: rep.pixelsHigh)
}

func save(_ size: NSSize, _ name: String, _ draw: () -> Void) {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    ctx.cgContext.translateBy(x: 0, y: size.height)
    ctx.cgContext.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx.cgContext, flipped: true)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}

// MARK: - Dessin

func background(_ rect: NSRect, light: Bool) {
    if light {
        NSGradient(colors: [NSColor(red: 0.95, green: 0.93, blue: 1, alpha: 1),
                            NSColor(red: 1, green: 0.94, blue: 0.93, alpha: 1)])!.draw(in: rect, angle: -30)
        return
    }
    NSGradient(colors: [NSColor(red: 0.07, green: 0.06, blue: 0.13, alpha: 1),
                        NSColor(red: 0.16, green: 0.07, blue: 0.22, alpha: 1)])!.draw(in: rect, angle: -30)
    let glows = [(0.15, 0.1, NSColor(red: 0.45, green: 0.3, blue: 1, alpha: 0.38)),
                 (0.9, 0.95, NSColor(red: 1, green: 0.45, blue: 0.6, alpha: 0.3)),
                 (0.5, 0.55, NSColor(red: 0.55, green: 0.35, blue: 1, alpha: 0.12))]
    for (x, y, color) in glows {
        let center = NSPoint(x: rect.width * x, y: rect.height * y)
        NSGradient(colors: [color, color.withAlphaComponent(0)])!
            .draw(fromCenter: center, radius: 0, toCenter: center, radius: max(rect.width, 1400) * 0.45, options: [])
    }
}

func font(_ size: CGFloat, _ weight: NSFont.Weight = .regular, rounded: Bool = false) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    guard rounded, let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
    return NSFont(descriptor: descriptor, size: size)!
}

@discardableResult
func text(_ string: String, _ point: NSPoint, _ font: NSFont, _ color: NSColor, centered: Bool = false, kern: CGFloat = 0)
    -> NSSize {
    let attributed = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .kern: kern])
    let size = attributed.size()
    attributed.draw(at: NSPoint(x: centered ? point.x - size.width / 2 : point.x, y: point.y))
    return size
}

func width(_ string: String, _ font: NSFont) -> CGFloat {
    NSAttributedString(string: string, attributes: [.font: font]).size().width
}

func shadowed(_ alpha: CGFloat, blur: CGFloat = 60, offset: CGFloat = 24, _ draw: () -> Void) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: offset), blur: blur, color: NSColor.black.withAlphaComponent(alpha).cgColor)
    draw()
    ctx.restoreGState()
}

func drawImage(_ image: NSImage, _ rect: NSRect, shadow: CGFloat = 0.55) {
    shadowed(shadow) {
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

/// Titre d'une image : petite étiquette colorée, grand titre et sous-titre, centrés. Renvoie la hauteur.
@discardableResult
func header(_ tag: String, _ title: String, _ subtitle: String, width canvas: CGFloat, scale: CGFloat = 1,
            light: Bool = false) -> CGFloat {
    let mid = canvas / 2
    var y = 80 * scale
    let tagFont = font(22 * scale, .bold), tagText = tag.uppercased()
    let tagWidth = width(tagText, tagFont) + tagText.count.cgFloat * 2.2 * scale + 44 * scale
    let pill = NSRect(x: mid - tagWidth / 2, y: y, width: tagWidth, height: 46 * scale)
    let accent = light ? NSColor(red: 0.45, green: 0.25, blue: 0.95, alpha: 1) : NSColor(red: 0.78, green: 0.66, blue: 1, alpha: 1)
    accent.withAlphaComponent(light ? 0.1 : 0.14).setFill()
    NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2).fill()
    accent.withAlphaComponent(0.35).setStroke()
    let border = NSBezierPath(roundedRect: pill.insetBy(dx: 1, dy: 1), xRadius: pill.height / 2, yRadius: pill.height / 2)
    border.lineWidth = 1.5 * scale
    border.stroke()
    text(tagText, NSPoint(x: mid, y: y + 10 * scale), tagFont, accent, centered: true, kern: 2.2 * scale)
    y += 46 * scale + 26 * scale
    let titleColor = light ? NSColor(white: 0.1, alpha: 1) : .white
    y += text(title, NSPoint(x: mid, y: y), font(66 * scale, .bold, rounded: true), titleColor, centered: true).height
    y += 12 * scale
    let subColor = light ? NSColor(white: 0.1, alpha: 0.6) : NSColor(white: 1, alpha: 0.68)
    y += text(subtitle, NSPoint(x: mid, y: y), font(32 * scale), subColor, centered: true).height
    return y + 70 * scale
}

extension Int { var cgFloat: CGFloat { CGFloat(self) } }

/// Une fenêtre factice avec du texte, une phrase sélectionnée et le panneau SnapBar au-dessus.
func scene(_ panelName: String, light: Bool = false, top: CGFloat, in canvas: CGFloat) -> (CGFloat, () -> Void) {
    let panel = load(panelName), size = pixels(panel)
    let fontSize: CGFloat = 34, lineHeight: CGFloat = 58
    let winTop = top, panelY = winTop + 110, selY = panelY + size.height + 30
    let height = selY + lineHeight * 3 + 70 - top
    let filler = english
        ? ["Notes from Monday's meeting", "Thanks everyone for the feedback, we're making good progress.",
           "Next step: finish the mockup before Friday.", "Remember to approve the budget with the team."]
        : ["Compte rendu de la réunion de lundi", "Merci à tous pour vos retours sur le projet, on avance bien.",
           "Prochaine étape : finaliser la maquette avant vendredi.", "Pensez à valider le budget avec l'équipe."]
    let prefix = tr("Note : ", "Note: ")
    let selection = tr("Bonjour, je suis aller au marcher hier avec mes amis.", "Hi, I goed to the market yesterday with my freinds.")
    let after = [tr("Je te raconte la suite demain, il y avait beaucoup de monde.", "I'll tell you the rest tomorrow, it was really busy."),
                 tr("À bientôt !", "See you soon!")]
    return (height + 80, {
        let win = NSRect(x: 150, y: winTop, width: canvas - 300, height: height)
        shadowed(light ? 0.18 : 0.5) {
            (light ? NSColor.white : NSColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1)).setFill()
            NSBezierPath(roundedRect: win, xRadius: 22, yRadius: 22).fill()
        }
        (light ? NSColor(white: 0, alpha: 0.1) : NSColor(white: 1, alpha: 0.1)).setStroke()
        let frame = NSBezierPath(roundedRect: win.insetBy(dx: 0.5, dy: 0.5), xRadius: 22, yRadius: 22)
        frame.lineWidth = 1.5
        frame.stroke()
        let lights = [NSColor(red: 1, green: 0.37, blue: 0.34, alpha: 1), NSColor(red: 1, green: 0.74, blue: 0.18, alpha: 1),
                      NSColor(red: 0.16, green: 0.79, blue: 0.25, alpha: 1)]
        for (i, color) in lights.enumerated() {
            color.setFill()
            NSBezierPath(ovalIn: NSRect(x: win.minX + 30 + CGFloat(i) * 36, y: win.minY + 26, width: 22, height: 22)).fill()
        }
        let ink = light ? NSColor(white: 0.15, alpha: 1) : NSColor(white: 0.92, alpha: 1), dim = ink.withAlphaComponent(0.35)
        let x0 = win.minX + 90, body = font(fontSize)
        var y = panelY + 12, line = 0
        while y + lineHeight <= selY - 10 {
            text(filler[line % filler.count], NSPoint(x: x0, y: y), body, dim)
            y += lineHeight
            line += 1
        }
        let prefixWidth = width(prefix, body), selectionWidth = width(selection, body)
        NSColor(red: 0.25, green: 0.45, blue: 1, alpha: light ? 0.28 : 0.55).setFill()
        NSBezierPath(roundedRect: NSRect(x: x0 + prefixWidth - 4, y: selY - 4, width: selectionWidth + 8, height: lineHeight - 6),
                     xRadius: 6, yRadius: 6).fill()
        text(prefix + selection, NSPoint(x: x0, y: selY), body, ink)
        for (i, string) in after.enumerated() {
            text(string, NSPoint(x: x0, y: selY + lineHeight * CGFloat(i + 1)), body, dim)
        }
        var panelX = x0 + prefixWidth + selectionWidth / 2 - size.width / 2
        panelX = min(max(panelX, win.minX + 40), win.maxX - size.width - 40)
        drawImage(panel, NSRect(x: panelX, y: panelY, width: size.width, height: size.height), shadow: light ? 0.2 : 0.55)
    })
}

// MARK: - Images

let canvas: CGFloat = 1800

// Bannière
do {
    let (sceneHeight, drawScene) = scene("raw-actions", top: 370, in: canvas)
    let height = 370 + sceneHeight
    save(NSSize(width: canvas, height: height), "hero") {
        background(NSRect(x: 0, y: 0, width: canvas, height: height), light: false)
        drawImage(NSImage(contentsOfFile: iconPath)!, NSRect(x: 150, y: 70, width: 240, height: 240), shadow: 0.4)
        text("SnapBar", NSPoint(x: 425, y: 80), font(116, .bold, rounded: true), .white)
        text(tr("Sélectionne du texte. Les bonnes actions apparaissent.", "Select text. The right actions appear."),
             NSPoint(x: 431, y: 222), font(40), NSColor(white: 1, alpha: 0.72))
        drawScene()
    }
}

// Barre au-dessus d'un texte
let barScenes: [(String, String, Bool, String, String, String)] = [
    ("scene-ai", "raw-ai", false, tr("Assistant IA", "AI assistant"), tr("Ton IA, à un clic", "Your AI, one click away"),
     tr("Corrige, reformule, raccourcis, traduis… là où tu écris.", "Fix, rephrase, shorten, translate… right where you write.")),
    ("scene-correct", "raw-result", false, tr("Corriger", "Fix"), tr("Les fautes, corrigées sur place", "Mistakes, fixed in place"),
     tr("Un clic remplace le texte sélectionné, dans n'importe quelle app.", "One click replaces the selected text, in any app.")),
    ("scene-translate", "raw-translate", false, tr("Traduire", "Translate"),
     tr("Traduis sans quitter ton app", "Translate without leaving your app"),
     tr("La traduction s'affiche juste au-dessus du texte.", "The translation shows up right above the text.")),
    ("scene-keyboard", "raw-keyboard", false, tr("Clavier", "Keyboard"),
     tr("Garde les mains sur le clavier", "Keep your hands on the keyboard"),
     tr("⌃⌘P ouvre la barre, les flèches choisissent, ↩ lance.", "⌃⌘P opens the bar, the arrows pick, ↩ runs.")),
    ("scene-light", "raw-light", true, tr("Apparence", "Appearance"),
     tr("Clair ou sombre, toujours lisible", "Light or dark, always readable"),
     tr("Suit le thème de ton Mac, en trois tailles.", "Follows your Mac's theme, in three sizes.")),
]
for (name, raw, light, tag, title, subtitle) in barScenes {
    let top: CGFloat = 330
    let (sceneHeight, drawScene) = scene(raw, light: light, top: top, in: canvas)
    let height = top + sceneHeight
    save(NSSize(width: canvas, height: height), name) {
        background(NSRect(x: 0, y: 0, width: canvas, height: height), light: light)
        header(tag, title, subtitle, width: canvas, light: light)
        drawScene()
    }
}

// Fenêtre « Écrire »
let composeScenes: [(String, String, String, String, String)] = [
    ("scene-compose", "compose-write", tr("Écrire", "Write"),
     tr("Une fenêtre pour écrire, partout", "A writing window, everywhere"),
     tr("⌃⌘E : tape ton texte, puis corrige, reformule ou traduis.", "⌃⌘E: type your text, then fix, rephrase or translate it.")),
    ("scene-reply", "compose-drafts", tr("Répondre", "Reply"),
     tr("Trois réponses, prêtes à envoyer", "Three replies, ready to send"),
     tr("Colle un message : accepter, décliner ou demander une précision.", "Paste a message: accept, decline or ask for details.")),
    ("scene-extract", "compose-extract", tr("Capture d'écran", "Screen capture"),
     tr("Lis le texte de n'importe quel écran", "Read text from any screen"),
     tr("⌃⌘T : les tableaux vont dans Excel, les rendez-vous dans Calendrier.",
        "⌃⌘T: tables go to Excel, appointments to Calendar.")),
    ("scene-history", "compose-history", tr("Historique", "History"),
     tr("Tout ce que l'IA a écrit, au même endroit", "Everything the AI wrote, in one place"),
     tr("Cherche, rouvre, copie. Gardé uniquement sur ton Mac.", "Search, reopen, copy. Stored only on your Mac.")),
]
for (name, raw, tag, title, subtitle) in composeScenes {
    let image = load(raw), size = pixels(image)
    let top: CGFloat = 330, height = top + size.height + 110
    save(NSSize(width: canvas, height: height), name) {
        background(NSRect(x: 0, y: 0, width: canvas, height: height), light: false)
        header(tag, title, subtitle, width: canvas)
        // Coins arrondis de la fenêtre : on découpe la capture pour effacer les bords carrés du fond.
        let rect = NSRect(x: (canvas - size.width) / 2, y: top, width: size.width, height: size.height)
        let shape = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: 30, yRadius: 30)
        shadowed(0.55) { NSColor(white: 0.13, alpha: 1).setFill(); shape.fill() }
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()
    }
}

// Réglages côte à côte
do {
    let tabs = [load("settings-general"), load("settings-actions"), load("settings-ai")]
    let size = pixels(tabs[0]), gap: CGFloat = 70, wide = size.width * 3 + gap * 4
    let top: CGFloat = 700, height = top + size.height + 110
    save(NSSize(width: wide, height: height), "settings") {
        background(NSRect(x: 0, y: 0, width: wide, height: height), light: false)
        header(tr("Réglages", "Settings"), tr("À ta façon", "Make it yours"),
               tr("Choisis tes actions, tes raccourcis et ton IA : locale ou Claude.",
                  "Pick your actions, your shortcuts and your AI: local or Claude."), width: wide, scale: 1.9)
        for (i, tab) in tabs.enumerated() {
            let rect = NSRect(x: gap + CGFloat(i) * (size.width + gap), y: top, width: size.width, height: size.height)
            let shape = NSBezierPath(roundedRect: rect, xRadius: 26, yRadius: 26)
            shadowed(0.55, blur: 50, offset: 20) { NSColor.black.setFill(); shape.fill() }
            NSGraphicsContext.saveGraphicsState()
            shape.addClip()
            tab.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
            NSColor(white: 1, alpha: 0.12).setStroke()
            shape.lineWidth = 2
            shape.stroke()
        }
    }
}
print("✅ \(out)")
