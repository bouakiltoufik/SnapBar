import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    let state: AppState

    var body: some View {
        TabView {
            GeneralSettings(state: state)
                .tabItem { Label("Général", systemImage: "gearshape") }
            ActionsSettings()
                .tabItem { Label("Actions", systemImage: "square.grid.2x2") }
            AISettings()
                .tabItem { Label("IA", systemImage: "sparkles") }
            AboutView()
                .tabItem { Label("À propos", systemImage: "info.circle") }
        }
        .frame(width: 560, height: 640)
    }
}

// MARK: - Général

struct GeneralSettings: View {
    let state: AppState
    @AppStorage(Prefs.enabled) private var enabled = true
    @AppStorage(Prefs.copyFallback) private var copyFallback = true
    @AppStorage(Prefs.longPressPaste) private var longPressPaste = true
    @AppStorage(Prefs.hotkeyEnabled) private var hotkeyEnabled = true
    @AppStorage(Prefs.composeEnabled) private var composeEnabled = true
    @AppStorage(Prefs.composeMode) private var composeMode = "write"
    @AppStorage(Prefs.composeUseSelection) private var composeUseSelection = true
    @AppStorage(Prefs.resultHistoryEnabled) private var resultHistoryEnabled = true
    @State private var confirmClearHistory = false
    @AppStorage(Prefs.barSize) private var barSize = "medium"
    @AppStorage(Prefs.theme) private var theme = "dark"
    @AppStorage(Prefs.position) private var position = "above"
    @AppStorage(Prefs.menuBarIcon) private var menuBarIcon = MenuBarIconStyle.selection.rawValue
    @AppStorage(Prefs.searchEngine) private var searchEngine = SearchEngine.google.rawValue
    @AppStorage(Prefs.customSearchURL) private var customSearchURL = ""
    @AppStorage(Prefs.translateTarget) private var translateTarget = "fr"
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section {
                HeaderCard(enabled: enabled)
            }

            Section("Fonctionnement") {
                Toggle("Afficher la barre quand je sélectionne du texte", isOn: $enabled)
                Toggle("Lancer SnapBar au démarrage du Mac", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in setLaunchAtLogin(newValue) }
                Toggle(isOn: $longPressPaste) {
                    Text("Appui long pour coller")
                    Text("Maintiens le clic ½ seconde dans un champ de texte : la barre propose « Coller ».")
                }
                Toggle(isOn: $copyFallback) {
                    Text("Mode compatibilité")
                    Text("Utilise ⌘C pour lire la sélection dans les apps qui ne la partagent pas (navigateurs…).")
                }
            }

            Section {
                Toggle("Raccourci clavier", isOn: $hotkeyEnabled)
                    .onChange(of: hotkeyEnabled) { HotkeyManager.shared.reload() }
                if hotkeyEnabled {
                    LabeledContent("Combinaison") { ShortcutRecorder() }
                }
            } header: {
                Text("Clavier")
            } footer: {
                Text(String(localized: """
                Le raccourci affiche la barre pour ta sélection. Ensuite : ← → pour choisir, ↩ pour \
                valider, esc pour fermer. Maintiens ⌘ pendant une sélection à la souris pour ne pas \
                afficher la barre.
                """))
            }

            Section {
                Toggle("Raccourci « Écrire »", isOn: $composeEnabled)
                    .onChange(of: composeEnabled) { HotkeyManager.shared.reload() }
                if composeEnabled {
                    LabeledContent("Combinaison") {
                        ShortcutRecorder(
                            keyCodeKey: Prefs.composeKeyCode, modifiersKey: Prefs.composeModifiers,
                            displayKey: Prefs.composeDisplay, defaultKeyCode: Prefs.defaultComposeKeyCode,
                            defaultDisplay: "E"
                        )
                    }
                }
                Picker("S'ouvre en mode", selection: $composeMode) {
                    Text("Écrire").tag("write")
                    Text("Demander").tag("ask")
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $composeUseSelection) {
                    Text("Reprendre le texte sélectionné")
                    Text("Si du texte est sélectionné à l'ouverture, il est placé dans la fenêtre.")
                }
                Toggle(isOn: $resultHistoryEnabled) {
                    Text("Garder l'historique des résultats")
                    Text(String(localized: """
                    Corrections, traductions, réponses proposées… à retrouver avec ⌘Y ou l'horloge. Gardé \
                    uniquement sur ce Mac (\(ResultHistory.limit) derniers).
                    """))
                }
                LabeledContent("Historique : \(ResultHistory.shared.entries.count) résultat(s)") {
                    Button("Effacer l'historique…", role: .destructive) { confirmClearHistory = true }
                        .disabled(ResultHistory.shared.entries.isEmpty)
                }
                .confirmationDialog("Effacer tout l'historique ?", isPresented: $confirmClearHistory) {
                    Button("Effacer", role: .destructive) { ResultHistory.shared.clear() }
                } message: {
                    Text("Les résultats enregistrés seront supprimés de ce Mac. Cette action est définitive.")
                }
            } header: {
                Text("Fenêtre « Écrire »")
            } footer: {
                Text(String(localized: """
                Une fenêtre pour écrire librement, corriger ou transformer un texte avec l'IA, ou lui \
                demander de rédiger. « Insérer » colle le résultat dans l'app où tu étais.
                """))
            }

            CaptureSettingsSection()

            Section("Apparence") {
                Picker("Taille", selection: $barSize) {
                    Text("Petite").tag("small")
                    Text("Normale").tag("medium")
                    Text("Grande").tag("large")
                }
                .pickerStyle(.segmented)
                Picker("Thème", selection: $theme) {
                    Text("Sombre").tag("dark")
                    Text("Clair").tag("light")
                    Text("Automatique").tag("auto")
                }
                .pickerStyle(.segmented)
                Picker("Position", selection: $position) {
                    Text("Au-dessus du texte").tag("above")
                    Text("En dessous").tag("below")
                }
                .pickerStyle(.segmented)
                Picker("Icône de la barre des menus", selection: $menuBarIcon) {
                    ForEach(MenuBarIconStyle.allCases) { style in
                        Label {
                            Text(style.title)
                        } icon: {
                            Image(nsImage: MenuBarIcon.image(style: style, enabled: true))
                        }
                        .tag(style.rawValue)
                    }
                }
            }

            Section("Recherche et traduction") {
                Picker("Moteur de recherche", selection: $searchEngine) {
                    ForEach(SearchEngine.allCases) { Text($0.title).tag($0.rawValue) }
                }
                if searchEngine == SearchEngine.custom.rawValue {
                    TextField("Adresse (*** = texte)", text: $customSearchURL,
                              prompt: Text("https://exemple.com/search?q=***"))
                }
                Picker("Traduire vers", selection: $translateTarget) {
                    ForEach(Languages.all, id: \.code) { Text($0.name).tag($0.code) }
                }
            }

            ExcludedAppsSection()

            Section("Permission") {
                HStack {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Accessibilité")
                            Text(state.accessibilityGranted
                                ? "Autorisée : SnapBar peut lire la sélection."
                                : "Nécessaire pour lire la sélection et coller le texte.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: state.accessibilityGranted
                            ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                            .foregroundStyle(state.accessibilityGranted ? .green : .orange)
                    }
                    Spacer()
                    if !state.accessibilityGranted {
                        Button("Autoriser…") { Accessibility.openSystemSettings() }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ isOn: Bool) {
        do {
            if isOn { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

struct HeaderCard: View {
    let enabled: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
                .resizable()
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text("SnapBar")
                    .font(.title2.weight(.semibold))
                Text("Sélectionne du texte n'importe où : les actions apparaissent.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(enabled ? "Actif" : "En pause")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(enabled ? Color.green.opacity(0.18) : Color.secondary.opacity(0.18)))
                .foregroundStyle(enabled ? .green : .secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Raccourci clavier

/// Bouton qui enregistre une combinaison de touches.
struct ShortcutRecorder: View {
    @AppStorage private var modifiers: Int
    @AppStorage private var keyCode: Int
    @AppStorage private var display: String
    @State private var recording = false
    @State private var monitor: Any?

    /// Par défaut : le raccourci de la barre. Passer d'autres clés pour un autre raccourci.
    init(
        keyCodeKey: String = Prefs.hotkeyKeyCode, modifiersKey: String = Prefs.hotkeyModifiers,
        displayKey: String = Prefs.hotkeyDisplay, defaultKeyCode: Int = Prefs.defaultHotkeyKeyCode,
        defaultDisplay: String = "P"
    ) {
        _modifiers = AppStorage(wrappedValue: Prefs.defaultHotkeyModifiers, modifiersKey)
        _keyCode = AppStorage(wrappedValue: defaultKeyCode, keyCodeKey)
        _display = AppStorage(wrappedValue: defaultDisplay, displayKey)
    }

    var body: some View {
        Button {
            recording ? stop() : start()
        } label: {
            Text(recording ? String(localized: "Tape ta combinaison…") : HotkeyManager.label(
                modifiers: modifiers,
                key: display
            ))
            .font(.system(.body, design: .rounded).weight(.semibold))
            .frame(minWidth: 140)
        }
        .help("Clique puis tape la combinaison (avec ⌘, ⌥ ou ⌃). Esc pour annuler.")
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        HotkeyManager.shared.unregister()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if Int(event.keyCode) == 53 { // esc
                stop()
                return nil
            }
            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard !flags.isDisjoint(with: [.command, .option, .control]) else {
                NSSound.beep()
                return nil
            }
            keyCode = Int(event.keyCode)
            modifiers = Int(flags.rawValue)
            display = HotkeyManager.keyName(for: event)
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        HotkeyManager.shared.reload()
    }
}

// MARK: - Apps exclues

struct ExcludedAppsSection: View {
    @State private var apps: [String] = UserDefaults.standard.stringArray(forKey: Prefs.excludedApps) ?? []

    var body: some View {
        Section {
            if apps.isEmpty {
                Text("Aucune app exclue.").foregroundStyle(.secondary)
            }
            ForEach(apps, id: \.self) { bundleID in
                HStack(spacing: 10) {
                    Image(nsImage: Self.icon(for: bundleID))
                        .resizable()
                        .frame(width: 20, height: 20)
                    Text(Self.name(for: bundleID))
                    Spacer()
                    Button {
                        update(apps.filter { $0 != bundleID })
                    } label: {
                        Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Retirer")
                }
            }
            Menu("Ajouter une app…") {
                ForEach(runningApps, id: \.self) { bundleID in
                    Button(Self.name(for: bundleID)) { update(apps + [bundleID]) }
                }
                Divider()
                Button("Choisir dans le dossier Applications…") { pickApp() }
            }
            .fixedSize()
        } header: {
            Text("Apps exclues")
        } footer: {
            Text("La barre n'apparaît pas automatiquement dans ces apps (le raccourci clavier fonctionne toujours).")
        }
    }

    private var runningApps: [String] {
        let own = Bundle.main.bundleIdentifier
        let ids = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier)
            .filter { $0 != own && !apps.contains($0) }
        return Array(Set(ids)).sorted { Self.name(for: $0) < Self.name(for: $1) }
    }

    private func update(_ newValue: [String]) {
        apps = newValue
        UserDefaults.standard.set(newValue, forKey: Prefs.excludedApps)
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        let ids = panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }.filter { !apps.contains($0) }
        update(apps + ids)
    }

    static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    static func icon(for bundleID: String) -> NSImage {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            return NSImage(systemSymbolName: "app", accessibilityDescription: nil) ?? NSImage()
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
