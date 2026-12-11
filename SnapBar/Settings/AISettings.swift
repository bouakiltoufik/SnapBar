import SwiftUI

// MARK: - IA

struct AISettings: View {
    @AppStorage(Prefs.provider) private var provider = AIProvider.local.rawValue
    @AppStorage(Prefs.localBaseURL) private var localBaseURL = Prefs.defaultLocalBaseURL
    @AppStorage(Prefs.localModel) private var localModel = Prefs.defaultLocalModel
    @AppStorage(Prefs.warmUpModel) private var warmUpModel = true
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
                    APIKeyField(provider: .local, placeholder: String(localized: "Facultative"))
                    Toggle(isOn: $warmUpModel) {
                        Text("Réveiller le modèle à l'avance")
                        Text(String(localized: """
                        Dès qu'une sélection apparaît ou que « Écrire » s'ouvre, SnapBar demande au serveur de \
                        recharger le modèle s'il dort : la réponse arrive sans les 5 à 10 s de réveil.
                        """))
                    }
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
