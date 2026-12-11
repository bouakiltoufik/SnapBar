import AppKit

extension AppState {
    /// « Capturer le texte » : zone de l'écran → texte lu → fenêtre « Écrire ».
    func captureText() {
        guard !isCapturing else { return }
        panel.hide()
        compose.hide()
        guard ScreenTextCapture.hasPermission else {
            askScreenCapturePermission()
            return
        }
        let app = ComposeController.frontApp()
        LocalClient.warmUp() // le modèle se charge pendant qu'on entoure la zone
        isCapturing = true
        Task {
            defer { isCapturing = false }
            do {
                guard let image = try await ScreenTextCapture.selectRegion() else { return } // annulé (esc)
                let recognized = try? await ScreenTextCapture.recognize(in: image)
                compose.open(captured: recognized?.text ?? "", table: recognized?.table, from: app)
            } catch {
                // Le plus souvent : permission « Enregistrement de l'écran » absente ou pas encore active.
                askScreenCapturePermission()
            }
        }
    }

    private func askScreenCapturePermission() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Autoriser l'enregistrement de l'écran")
        alert.informativeText = String(localized: """
        Pour lire le texte d'une zone de l'écran, SnapBar a besoin de la permission « Enregistrement de \
        l'écran ». Active SnapBar dans la liste des Réglages Système. macOS demandera ensuite de quitter \
        et rouvrir SnapBar.
        """)
        alert.addButton(withTitle: String(localized: "Ouvrir les Réglages"))
        alert.addButton(withTitle: String(localized: "Annuler"))
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn { ScreenTextCapture.openSystemSettings() }
    }

    /// Debug : `open SnapBar.app --args -SnapBarOCR image.png` écrit le texte lu dans `image.png.txt`
    /// et la table du clavier dans `image.png.keys.txt`, puis quitte.
    func runOCRDebugIfRequested() -> Bool {
        #if DEBUG
            if AIBenchmark.runIfRequested() { return true }
        #endif
        if runCaptureTestIfRequested() { return true }
        guard let path = UserDefaults.standard.string(forKey: "SnapBarOCR") else { return false }
        Task {
            let url = URL(fileURLWithPath: path)
            var text = "(image illisible)"
            if let source = CGImageSourceCreateWithURL(url as CFURL, nil),
               let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
            {
                if let recognized = try? await ScreenTextCapture.recognize(in: image) {
                    text = recognized.text + "\n\n--- TABLEAU\n"
                        + (recognized.table?.map { $0.joined(separator: " | ") }.joined(separator: "\n") ?? "(aucun)")
                        + "\n\n--- REPÉRÉ\n"
                        + Extractor.items(text: recognized.text, table: recognized.table)
                        .map { "[\($0.kind)] \($0.title) → \($0.value)" }.joined(separator: "\n")
                }
            }
            try? text.write(toFile: path + ".txt", atomically: true, encoding: .utf8)

            let map = KeyTyper.currentKeyMap()
            let sample = "Bonjour à tous, ça va ? Être prêt : 100 € @ # « ok » ñ ü ô\n"
            let report = sample.map { char -> String in
                let strokes = map.strokes(for: String(char))?.map { stroke in
                    "\(stroke.keyCode)" + (stroke.flags.contains(.maskShift) ? "⇧" : "")
                        + (stroke.flags.contains(.maskAlternate) ? "⌥" : "")
                }.joined(separator: "+")
                return "\(char == "\n" ? "↩" : String(char)) → \(strokes ?? "ABSENT")"
            }.joined(separator: "\n")
            try? report.write(toFile: path + ".keys.txt", atomically: true, encoding: .utf8)
            NSApp.terminate(nil)
        }
        return true
    }

    /// Debug : capture non interactive d'un coin de l'écran (`-SnapBarCaptureTest <dossier>`).
    private func runCaptureTestIfRequested() -> Bool {
        guard let dir = UserDefaults.standard.string(forKey: "SnapBarCaptureTest") else { return false }
        do {
            // Debug : capture non interactive d'un coin de l'écran, pour tester la permission.
            Task {
                let screen = NSScreen.screens[0]
                let rect = CGRect(x: screen.frame.minX, y: screen.frame.maxY - 700, width: 1000, height: 700)
                var failure = ""
                var image: CGImage?
                do { image = try await ScreenTextCapture.captureImage(of: rect, on: screen) } catch {
                    failure = error.localizedDescription
                }
                var text: String?
                if let image { text = try? await ScreenTextCapture.recognizeText(in: image) }
                let report = "permission=\(ScreenTextCapture.hasPermission) image=\(image != nil) \(failure)\n\(text ?? "(rien)")"
                try? report.write(toFile: dir + "/capture-test.txt", atomically: true, encoding: .utf8)
                try? FileManager.default.copyItem(at: ScreenTextCapture.lastCaptureURL,
                                                  to: URL(fileURLWithPath: dir + "/capture-test.png"))
                NSApp.terminate(nil)
            }
            return true
        }
    }
}
