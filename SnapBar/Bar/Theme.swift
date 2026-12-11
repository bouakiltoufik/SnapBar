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
}

/// Fond flouté natif macOS (comme les HUD système), avec coins arrondis.
struct VisualEffectBackground: NSViewRepresentable {
    var cornerRadius: CGFloat

    func makeNSView(context _: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active // reste flouté même si SnapBar n'est pas l'app active
        view.maskImage = Self.mask(radius: cornerRadius)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context _: Context) {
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
