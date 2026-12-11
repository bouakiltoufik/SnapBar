import SwiftUI

/// Réglages de « Capturer le texte » (lecture d'une zone de l'écran).
struct CaptureSettingsSection: View {
    @AppStorage(Prefs.captureEnabled) private var captureEnabled = true
    @AppStorage(Prefs.remoteInsert) private var remoteInsert = "paste"
    private let state = AppState.shared

    var body: some View {
        Section {
            Toggle("Raccourci « Capturer le texte »", isOn: $captureEnabled)
                .onChange(of: captureEnabled) { HotkeyManager.shared.reload() }
            if captureEnabled {
                LabeledContent("Combinaison") {
                    ShortcutRecorder(
                        keyCodeKey: Prefs.captureKeyCode, modifiersKey: Prefs.captureModifiers,
                        displayKey: Prefs.captureDisplay, defaultKeyCode: Prefs.defaultCaptureKeyCode,
                        defaultDisplay: "T"
                    )
                }
            }
            Picker(selection: $remoteInsert) {
                Text("Coller (⌃V)").tag("paste")
                Text("Taper le texte").tag("type")
            } label: {
                Text("Insérer dans Windows App")
                Text("« Taper le texte » marche même si le presse-papiers est bloqué, mais c'est plus lent.")
            }
            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Enregistrement de l'écran")
                        Text(state.screenCaptureGranted
                            ? "Autorisé : SnapBar peut lire le texte d'une zone de l'écran."
                            : "Nécessaire pour lire le texte à l'écran. Relance SnapBar après l'avoir accordé.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: state.screenCaptureGranted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                        .foregroundStyle(state.screenCaptureGranted ? .green : .orange)
                }
                Spacer()
                if !state.screenCaptureGranted {
                    Button("Autoriser…") { ScreenTextCapture.openSystemSettings() }
                }
            }
        } header: {
            Text("Capturer le texte")
        } footer: {
            Text(String(localized: """
            Entoure une zone de l'écran : le texte est lu sur ton Mac (sans Internet) et s'ouvre \
            dans la fenêtre « Écrire ». Idéal pour Windows App, les images et les PDF scannés.
            """))
        }
    }
}
