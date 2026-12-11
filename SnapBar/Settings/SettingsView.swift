import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let state: AppState

    var body: some View {
        TabView {
            GeneralSettings(state: state)
                .tabItem { Label("Général", systemImage: "gearshape") }
            AISettings()
                .tabItem { Label("IA", systemImage: "sparkles") }
            AboutView()
                .tabItem { Label("À propos", systemImage: "info.circle") }
        }
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Général

struct GeneralSettings: View {
    let state: AppState
    @AppStorage(Prefs.enabled) private var enabled = true
    @AppStorage(Prefs.copyFallback) private var copyFallback = true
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
                Toggle(isOn: $copyFallback) {
                    Text("Mode compatibilité")
                    Text("Utilise ⌘C pour lire la sélection dans les apps qui ne la partagent pas (navigateurs, apps web…).")
                }
            }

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
                        Image(systemName: state.accessibilityGranted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                            .foregroundStyle(state.accessibilityGranted ? .green : .orange)
                    }
                    Spacer()
                    if !state.accessibilityGranted {
                        Button("Autoriser…") { Accessibility.openSystemSettings() }
                    }
                }
            }

            Section("Traduction") {
                Picker("Traduire vers", selection: $translateTarget) {
                    Text("Français").tag("fr")
                    Text("Anglais").tag("en")
                    Text("Arabe").tag("ar")
                    Text("Espagnol").tag("es")
                    Text("Allemand").tag("de")
                    Text("Italien").tag("it")
                }
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

struct HeaderCard: View {
    let enabled: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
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

// MARK: - IA

struct AISettings: View {
    @AppStorage(Prefs.provider) private var provider = AIProvider.local.rawValue
    @AppStorage(Prefs.localBaseURL) private var localBaseURL = Prefs.defaultLocalBaseURL
    @AppStorage(Prefs.localModel) private var localModel = Prefs.defaultLocalModel
    @AppStorage(Prefs.claudeModel) private var claudeModel = Prefs.defaultClaudeModel

    @State private var testState: TestState = .idle

    enum TestState: Equatable {
        case idle, running, success(String), failure(String)
    }

    private var selectedProvider: AIProvider { AIProvider(rawValue: provider) ?? .local }

    var body: some View {
        Form {
            Section {
                Picker("Moteur", selection: $provider) {
                    ForEach(AIProvider.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
            } footer: {
                Text(selectedProvider == .local
                    ? "Ton modèle tourne sur ce Mac : gratuit et privé, rien ne sort de ta machine."
                    : "Le texte est envoyé à l'API Claude d'Anthropic (payant à l'usage).")
            }

            if selectedProvider == .local {
                Section("Serveur local (compatible OpenAI)") {
                    TextField("Adresse", text: $localBaseURL, prompt: Text(Prefs.defaultLocalBaseURL))
                    TextField("Modèle", text: $localModel, prompt: Text(Prefs.defaultLocalModel))
                    APIKeyField(provider: .local, placeholder: "Facultative")
                }
            } else {
                Section("Claude") {
                    APIKeyField(provider: .claude, placeholder: "sk-ant-…")
                    TextField("Modèle", text: $claudeModel, prompt: Text(Prefs.defaultClaudeModel))
                    Link("Créer une clé API sur console.anthropic.com",
                         destination: URL(string: "https://console.anthropic.com/settings/keys")!)
                        .font(.callout)
                }
            }

            Section {
                HStack {
                    Button {
                        runTest()
                    } label: {
                        Label("Tester la connexion", systemImage: "bolt.horizontal.circle")
                    }
                    .disabled(testState == .running)
                    Spacer()
                    testStatus
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: provider) { testState = .idle }
    }

    @ViewBuilder private var testStatus: some View {
        switch testState {
        case .idle:
            EmptyView()
        case .running:
            ProgressView().controlSize(.small)
        case let .success(reply):
            Label("Ça marche : « \(reply) »", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .lineLimit(1)
        case let .failure(message):
            Label(message, systemImage: "xmark.octagon.fill")
                .foregroundStyle(.red)
                .lineLimit(3)
                .font(.callout)
        }
    }

    private func runTest() {
        testState = .running
        Task {
            do {
                let reply = try await AIClient.run(
                    instruction: "Corrige les fautes d'orthographe.",
                    text: "Bonjour, sa marche bien"
                )
                testState = .success(String(reply.prefix(40)))
            } catch {
                testState = .failure(error.localizedDescription)
            }
        }
    }
}

/// Champ de clé API enregistrée dans le trousseau.
struct APIKeyField: View {
    let provider: AIProvider
    let placeholder: String

    @State private var draft = ""
    @State private var hasKey = false

    var body: some View {
        LabeledContent("Clé API") {
            if hasKey {
                HStack {
                    Label("Enregistrée dans le trousseau", systemImage: "lock.fill")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Supprimer", role: .destructive) {
                        Keychain.delete(account: provider.keychainAccount)
                        hasKey = false
                    }
                }
            } else {
                HStack {
                    SecureField("", text: $draft, prompt: Text(placeholder))
                        .textFieldStyle(.roundedBorder)
                    Button("Enregistrer") {
                        let value = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !value.isEmpty else { return }
                        hasKey = Keychain.save(value, account: provider.keychainAccount)
                        draft = ""
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .onAppear { hasKey = Keychain.read(account: provider.keychainAccount) != nil }
    }
}

// MARK: - À propos

struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 84, height: 84)
            Text("SnapBar").font(.title.weight(.semibold))
            Text("Version \(version)").foregroundStyle(.secondary)
            Text("Sélectionne du texte dans n'importe quelle app :\ncopier, chercher, traduire, corriger avec l'IA.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .font(.callout)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }
}
