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
    let panel = PanelController()
    @ObservationIgnored private lazy var monitor = SelectionMonitor(panel: panel)

    func start() {
        if !Accessibility.isTrusted { Accessibility.prompt() }
        monitor.start()
        showDemoIfRequested()
        // Met à jour l'état de la permission (l'utilisateur peut l'accorder à tout moment).
        Task {
            while true {
                try? await Task.sleep(for: .seconds(2))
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
            await exportSettings(to: dir)
            NSApp.terminate(nil)
        }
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
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Toggle("SnapBar activé", isOn: $enabled)
            .keyboardShortcut("e")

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
