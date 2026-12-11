import AppKit
import SwiftUI

@main
struct SnapBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @AppStorage(Prefs.enabled) private var enabled = true
    @AppStorage(Prefs.menuBarIcon) private var menuBarIcon = MenuBarIconStyle.selection.rawValue

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent(state: AppState.shared)
        } label: {
            Image(nsImage: MenuBarIcon.image(style: MenuBarIconStyle(rawValue: menuBarIcon) ?? .selection, enabled: enabled))
        }
        Settings {
            SettingsView(state: AppState.shared)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        Prefs.registerDefaults()
        AppState.shared.start()
    }
}

/// État global de l'app : permission d'accessibilité, barre flottante, surveillance de la sélection.
@Observable
final class AppState {
    static let shared = AppState()

    var accessibilityGranted = Accessibility.isTrusted
    var screenCaptureGranted = ScreenTextCapture.hasPermission
    @ObservationIgnored var isCapturing = false
    let panel = PanelController()
    let compose = ComposeController()
    @ObservationIgnored private lazy var monitor = SelectionMonitor(panel: panel)

    func start() {
        if !Accessibility.isTrusted { Accessibility.prompt() }
        HotkeyManager.shared.onCompose = { [weak self] in self?.toggleCompose() }
        HotkeyManager.shared.onCapture = { [weak self] in self?.captureText() }
        panel.model.onReply = { [weak self] message in self?.compose.openReply(to: message) }
        panel.model.onCompose = { [weak self] text in self?.compose.open(text: text) }
        monitor.start()
        if runOCRDebugIfRequested() { return }
        showDemoIfRequested()
        // Met à jour l'état de la permission (l'utilisateur peut l'accorder à tout moment).
        Task {
            while true {
                try? await Task.sleep(for: .seconds(2))
                let screen = ScreenTextCapture.hasPermission
                if screen != screenCaptureGranted { screenCaptureGranted = screen }
                let trusted = Accessibility.isTrusted
                if trusted != accessibilityGranted {
                    accessibilityGranted = trusted
                    if trusted { monitor.restart() }
                }
            }
        }
    }
}

extension AppState {
    /// Ouvre ou ferme la fenêtre « Écrire ».
    func toggleCompose() {
        panel.hide()
        compose.toggle()
    }

    /// Mode démo pour vérifier le design : `open SnapBar.app --args -SnapBarDemo ai`
    /// (valeurs : actions, ai, loading, result, error, message).
    func showDemoIfRequested() {
        if let dir = UserDefaults.standard.string(forKey: "SnapBarSnapshots") {
            exportSnapshots(to: URL(fileURLWithPath: dir))
            return
        }
        guard let demo = UserDefaults.standard.string(forKey: "SnapBarDemo") else { return }
        showDemo(demo)
    }

    /// Debug : `open SnapBar.app --args -SnapBarSnapshots /un/dossier` exporte chaque écran en PNG.
    private func exportSnapshots(to dir: URL) {
        MenuBarIcon.exportPreview(to: dir.appendingPathComponent("menubar-icon.png"))
        Task {
            for mode in ["actions", "keyboard", "ai", "loading", "result", "translate", "error", "message", "light"] {
                showDemo(mode)
                try? await Task.sleep(for: .milliseconds(700))
                panel.snapshot(to: dir.appendingPathComponent("bar-\(mode).png"))
                panel.snapshot(to: dir.appendingPathComponent("raw-\(mode).png"), background: false)
            }
            panel.hide()
            await exportCompose(to: dir)
            await exportSettings(to: dir)
            NSApp.terminate(nil)
        }
    }

    /// Debug : captures de la fenêtre « Écrire » (saisie, différences, question libre).
    private func exportCompose(to dir: URL) async {
        let model = compose.model
        let original = "Bonjour, je voulais savoir si on pourrais décaler la réunion a jeudi car je suis pas dispo mardi"
        let corrected = "Bonjour, je voulais savoir si on pourrait décaler la réunion à jeudi, car je ne suis pas "
            + "disponible mardi."
        let correct = AIItem.builtIns[0]
        model.prepare(selection: original, appName: "Mail")
        compose.show()
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-write.png"))

        model.show(ComposeResult(
            title: correct.title, icon: correct.icon, tint: correct.color, output: corrected,
            diff: TextDiff.segments(from: original, to: corrected), source: .action(correct, input: original)
        ))
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-diff.png"))

        model.mode = .ask
        let request = "Rédige un mail court pour décaler la réunion de mardi à jeudi"
        model.show(ComposeResult(
            title: "Réponse", icon: "sparkles", tint: .purple,
            output: "Bonjour à tous,\n\nJe vous propose de décaler la réunion de mardi à jeudi, même heure. "
                + "Dites-moi si cela vous convient.\n\nMerci et bonne journée",
            diff: nil, source: .ask(request)
        ))
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-ask.png"))

        compose.hide()
        compose.open(
            captured: "Merci de valider le devis avant vendredi, le client attend notre retour pour lancer la commande.",
            from: nil
        )
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-capture.png"))

        // Texte capturé très long : le champ doit défiler sans déborder sur le reste.
        compose.hide()
        compose.open(captured: Array(repeating: "Une longue ligne de texte capturée sur l'écran pour vérifier "
                + "que le champ défile au lieu de déborder sur l'en-tête et les actions.", count: 14)
            .joined(separator: "\n"), from: nil)
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-long.png"))
        await exportComposeExtras(to: dir)
        compose.hide()
    }

    /// Debug : captures de « Extraire » et « Répondre ».
    private func exportComposeExtras(to dir: URL) async {
        let model = compose.model
        compose.hide()
        let captured = "Rendez-vous mardi 16 décembre 2026 à 14h30 au 12 rue de la Paix, 75002 Paris. "
            + "Dossier n° 2024-00187 · contact : 06 12 34 56 78 · julie.martin@exemple.fr"
        compose.open(captured: captured, table: [["Produit", "Qté", "Prix"], ["Licence", "3", "450 €"],
                                                 ["Support", "1", "1 200 €"]], from: nil)
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-extract.png"))

        compose.hide()
        let message = "Bonjour Sam, est-ce que tu peux m'envoyer le devis mis à jour avant vendredi ? "
            + "Le client veut lancer la commande la semaine prochaine. Merci, Julie"
        compose.openReply(to: message)
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-reply.png"))

        model.setPhase(.drafts([
            ReplyDraft(id: 0, label: "Accepter", text: "Bonjour Julie, pas de souci, je te prépare le devis mis à jour "
                + "et je te l'envoie avant vendredi sans faute. Bon courage pour la commande !"),
            ReplyDraft(id: 1, label: "Décliner", text: "Bonjour Julie, malheureusement je ne pourrai pas tenir ce "
                + "délai : j'ai beaucoup de dossiers en cours. Est-ce que lundi pourrait convenir ?"),
            ReplyDraft(id: 2, label: "Demander une précision", text: "Bonjour Julie, je m'en occupe ! Y a-t-il des "
                + "modifications précises à intégrer, ou seulement une mise à jour des tarifs ?"),
        ]))
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-drafts.png"))
        compose.hide()

        let now = Date()
        ResultHistory.shared.showDemo([
            HistoryEntry(date: now.addingTimeInterval(-40), title: "Corriger", icon: "checkmark.seal.fill",
                         tint: "green", input: "la reunion et reporter a jeudi",
                         output: "La réunion est reportée à jeudi.", app: "Mail", diffable: true),
            HistoryEntry(date: now.addingTimeInterval(-900), title: "Réponse · Accepter",
                         icon: "arrowshape.turn.up.left.fill", tint: "mint", input: "Peux-tu m'envoyer le devis ?",
                         output: "Bonjour Julie, pas de souci, je te prépare le devis mis à jour et je te l'envoie "
                             + "avant vendredi sans faute. Bon courage pour la commande !", app: "Outlook"),
            HistoryEntry(date: now.addingTimeInterval(-7200), title: "En anglais", icon: "globe", tint: "cyan",
                         input: "Merci pour votre retour rapide.", output: "Thank you for your quick feedback.",
                         app: "Windows App", diffable: true),
            HistoryEntry(date: now.addingTimeInterval(-90000), title: "Ton pro", icon: "briefcase.fill",
                         tint: "indigo", input: "", output: "Je reviens vers vous dès que j'ai plus d'informations "
                             + "sur le planning de livraison.", app: "Teams"),
        ])
        compose.openHistory()
        try? await Task.sleep(for: .milliseconds(700))
        compose.snapshot(to: dir.appendingPathComponent("compose-history.png"))
        compose.hide()
    }

    /// Debug : capture des onglets de réglages (fenêtre hors écran, thème sombre).
    private func exportSettings(to dir: URL) async {
        let tabs: [(String, AnyView)] = [
            ("general", AnyView(GeneralSettings(state: self))),
            ("actions", AnyView(ActionsSettings())),
            ("ai", AnyView(AISettings())),
        ]
        for (name, view) in tabs {
            let size = NSSize(width: 560, height: 640)
            let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height)
                .background(Color(nsColor: .windowBackgroundColor)))
            let window = NSWindow(
                contentRect: NSRect(origin: NSPoint(x: -4000, y: -4000), size: size),
                styleMask: [.borderless], backing: .buffered, defer: false
            )
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = .windowBackgroundColor
            window.contentView = hosting
            window.orderFrontRegardless()
            try? await Task.sleep(for: .milliseconds(800))
            hosting.layoutSubtreeIfNeeded()
            if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?
                    .write(to: dir.appendingPathComponent("settings-\(name).png"))
            }
            window.orderOut(nil)
        }
    }

    private func showDemo(_ demo: String) {
        let frame = NSScreen.main?.frame ?? .zero
        let anchor = NSRect(x: frame.midX, y: frame.midY, width: 0, height: 20)
        let sample = Selection(text: "Bonjour, je suis aller au marcher hier avec mes amis.", editability: .yes)
        if demo == "light" { UserDefaults.standard.set("light", forKey: Prefs.theme) }
        panel.show(sample, anchor: anchor, keyboard: demo == "keyboard")
        if demo == "light" { UserDefaults.standard.removeObject(forKey: Prefs.theme) }
        let correct = AIItem.builtIns[0]
        let header = BarHeader(title: correct.title, icon: correct.icon, tint: correct.color)
        switch demo {
        case "ai": panel.model.setMode(.ai)
        case "loading": panel.model.setMode(.loading(header))
        case "result":
            panel.model.setMode(.result(
                header, text: "Bonjour, je suis allé au marché hier avec mes amis.", canReplace: true
            ))
        case "translate":
            let translation = BarHeader(title: "Traduction (anglais)", icon: "character.bubble.fill", tint: .teal)
            panel.model.setMode(.result(
                translation, text: "Hello, I went to the market yesterday with my friends.", canReplace: true
            ))
        case "error": panel.model.setMode(.error("Le serveur local ne répond pas. Lance Splash, puis réessaie."))
        case "message": panel.model.setMode(.message("Copié"))
        default: break
        }
    }
}

/// Menu de l'icône dans la barre des menus.
struct MenuBarContent: View {
    let state: AppState
    @AppStorage(Prefs.enabled) private var enabled = true
    @AppStorage(Prefs.composeModifiers) private var composeModifiers = Prefs.defaultHotkeyModifiers
    @AppStorage(Prefs.composeDisplay) private var composeDisplay = "E"

    @AppStorage(Prefs.captureModifiers) private var captureModifiers = Prefs.defaultHotkeyModifiers
    @AppStorage(Prefs.captureDisplay) private var captureDisplay = "T"

    private var composeShortcut: String { HotkeyManager.label(modifiers: composeModifiers, key: composeDisplay) }
    private var captureShortcut: String { HotkeyManager.label(modifiers: captureModifiers, key: captureDisplay) }
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Toggle("SnapBar activé", isOn: $enabled)
            .keyboardShortcut("e")

        Divider()

        Button("Écrire… (\(composeShortcut))") { state.toggleCompose() }
        Button("Capturer le texte… (\(captureShortcut))") { state.captureText() }
        Button("Historique…") {
            state.panel.hide()
            state.compose.openHistory()
        }

        Divider()

        if state.accessibilityGranted {
            Label("Accessibilité autorisée", systemImage: "checkmark.circle")
        } else {
            Button("⚠︎ Autoriser l'accessibilité…") { Accessibility.openSystemSettings() }
        }

        Divider()

        Button("Réglages…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")

        Button("Quitter SnapBar") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
