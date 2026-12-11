import AppKit
import ScreenCaptureKit
import Vision

/// « Capturer le texte » : on entoure une zone de l'écran, macOS y lit le texte (sur le Mac, hors ligne).
/// Utile là où la sélection est impossible : Windows App, images, PDF scannés, vidéos…
enum ScreenTextCapture {
    /// Permission « Enregistrement de l'écran » (macOS ne la relit qu'au lancement de l'app).
    static var hasPermission: Bool { CGPreflightScreenCaptureAccess() }

    /// Ajoute SnapBar à la liste des Réglages Système, puis ouvre la bonne page.
    static func openSystemSettings() {
        CGRequestScreenCaptureAccess()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    /// L'utilisateur entoure une zone, puis SnapBar la capture lui-même (ScreenCaptureKit).
    /// Renvoie nil si l'utilisateur annule (esc).
    static func selectRegion() async throws -> CGImage? {
        guard let (rect, screen) = await RegionSelector().select() else { return nil }
        try? await Task.sleep(for: .milliseconds(60)) // le voile a bien disparu
        return try await captureImage(of: rect, on: screen)
    }

    /// Capture une zone (coordonnées globales, origine en bas à gauche) d'un écran, sans les fenêtres de SnapBar.
    static func captureImage(of rect: CGRect, on screen: NSScreen) async throws -> CGImage {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let screenID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        guard let display = content.displays.first(where: { $0.displayID == screenID }) ?? content.displays.first
        else { throw AIError(message: "Écran introuvable.") }
        let ownWindows = content.windows.filter {
            $0.owningApplication?.processID == ProcessInfo.processInfo.processIdentifier
        }
        let filter = SCContentFilter(display: display, excludingWindows: ownWindows)

        // ScreenCaptureKit : origine en haut à gauche de l'écran.
        let local = CGRect(x: rect.minX - screen.frame.minX, y: screen.frame.maxY - rect.maxY,
                           width: rect.width, height: rect.height)
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = local
        configuration.width = Int(local.width * screen.backingScaleFactor)
        configuration.height = Int(local.height * screen.backingScaleFactor)
        configuration.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
        saveForDiagnosis(image)
        return image
    }

    /// Dernière capture, gardée pour comprendre un échec (« aucun texte trouvé »).
    static var lastCaptureURL: URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("com.snapbar.SnapBar", isDirectory: true)
        try? FileManager.default.createDirectory(at: caches, withIntermediateDirectories: true)
        return caches.appendingPathComponent("derniere-capture.png")
    }

    private static func saveForDiagnosis(_ image: CGImage) {
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: lastCaptureURL)
    }

    /// Lit le texte de l'image (français et anglais), en reconstituant lignes et paragraphes.
    static func recognizeText(in image: CGImage) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["fr-FR", "en-US"]
            try VNImageRequestHandler(cgImage: image).perform([request])
            return layout(request.results ?? [])
        }.value
    }

    private struct Line {
        var text: String
        var box: CGRect
    }

    /// Remet les morceaux lus dans l'ordre de lecture. Une ligne qui remplit presque toute la largeur
    /// est la suite du même paragraphe (on la recolle avec un espace) ; un grand écart crée un paragraphe.
    private nonisolated static func layout(_ observations: [VNRecognizedTextObservation]) -> String {
        let items = observations
            .compactMap { observation -> Line? in
                guard let text = observation.topCandidates(1).first?.string else { return nil }
                return Line(text: text, box: observation.boundingBox)
            }
            .sorted { $0.box.midY > $1.box.midY } // Vision : origine en bas à gauche

        // Regroupe les morceaux posés sur la même ligne (colonnes, cellules…).
        var groups: [[Line]] = []
        for item in items {
            if let first = groups.last?.first,
               abs(first.box.midY - item.box.midY) < min(first.box.height, item.box.height) * 0.5
            {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
        let rows = groups.map { group in
            let sorted = group.sorted { $0.box.minX < $1.box.minX }
            return Line(text: sorted.map(\.text).joined(separator: "  "),
                        box: sorted.dropFirst().reduce(sorted[0].box) { $0.union($1.box) })
        }

        let fullWidth = rows.map(\.box.width).max() ?? 1
        var result = ""
        var previous: Line?
        for row in rows {
            if let previous {
                let gap = previous.box.minY - row.box.maxY
                let lineHeight = max(previous.box.height, row.box.height)
                if gap > lineHeight * 0.9 {
                    result += "\n\n"
                } else if previous.box.width >= fullWidth * 0.75, !previous.text.hasSuffix(":") {
                    result += " "
                } else {
                    result += "\n"
                }
            }
            result += row.text
            previous = row
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
