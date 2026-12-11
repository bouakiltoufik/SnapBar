import AppKit

extension NSView {
    /// Image de la vue en résolution ×2, nette même quand l'écran principal n'est pas Retina
    /// (captures de contrôle et images du README).
    func snapshotRep(scale: CGFloat = 2) -> NSBitmapImageRep? {
        let rect = bounds
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(rect.width * scale), pixelsHigh: Int(rect.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return nil }
        rep.size = rect.size
        cacheDisplay(in: rect, to: rep)
        return rep
    }
}
