import AppKit
import SwiftUI

// MARK: - Thème & fond

enum Theme {
    static let aiGradient = LinearGradient(
        colors: [Color(red: 0.73, green: 0.55, blue: 1.0), Color(red: 1.0, green: 0.48, blue: 0.68),
                 Color(red: 1.0, green: 0.72, blue: 0.38)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.49, green: 0.36, blue: 1.0), Color(red: 0.85, green: 0.35, blue: 0.75)],
        startPoint: .leading, endPoint: .trailing
    )

    /// Échelle selon le réglage « Taille ».
    static func scale(for size: String) -> CGFloat {
        switch size {
        case "small": 0.88
        case "large": 1.15
        default: 1
        }
    }
}

extension EnvironmentValues {
    /// Facteur de taille de la barre (petite / normale / grande).
    @Entry var barScale: CGFloat = 1
}

/// Fond flouté natif macOS, avec coins arrondis : HUD en sombre, popover en clair.
struct VisualEffectBackground: NSViewRepresentable {
    var cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active // reste flouté même si SnapBar n'est pas l'app active
        update(view, dark: context.environment.colorScheme == .dark)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        update(view, dark: context.environment.colorScheme == .dark)
    }

    private func update(_ view: NSVisualEffectView, dark: Bool) {
        view.material = dark ? .hudWindow : .popover
        view.maskImage = Self.mask(radius: cornerRadius)
    }

    private static func mask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
