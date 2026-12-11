import AppKit
import SwiftUI

// MARK: - À propos

struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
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
