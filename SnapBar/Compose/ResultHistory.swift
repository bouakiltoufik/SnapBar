import AppKit
import SwiftUI

/// Un texte produit par l'IA (correction, traduction, réponse proposée…), gardé pour le retrouver plus tard.
struct HistoryEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    let title: String
    let icon: String
    /// Nom de couleur de `Palette` (« green », « mint »…).
    let tint: String
    /// Texte de départ (sélection, message reçu ou demande).
    let input: String
    let output: String
    /// L'app où l'on était (ex. « Mail »).
    var app: String?
    /// Vrai pour une transformation de texte (corriger, reformuler…) : on peut montrer les différences.
    var diffable = false

    var color: Color { Palette.color(tint) }
}

/// Historique des résultats de SnapBar (barre et fenêtre « Écrire »).
/// Stocké uniquement sur ce Mac, dans ~/Library/Application Support/SnapBar/historique.json.
@Observable
final class ResultHistory {
    static let shared = ResultHistory()
    static let limit = 200

    private(set) var entries: [HistoryEntry] = []
    /// Captures de démo : historique fictif en mémoire, jamais enregistré.
    @ObservationIgnored private var demo = false

    private let url: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SnapBar", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("historique.json")
    }()

    private init() {
        if let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode([HistoryEntry].self, from: data)
        {
            entries = saved
        }
    }

    var isEnabled: Bool { UserDefaults.standard.bool(forKey: Prefs.resultHistoryEnabled) }

    func record(title: String, icon: String, tint: String, input: String, output: String, diffable: Bool = false) {
        let output = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isEnabled, !output.isEmpty else { return }
        // Même résultat que le dernier (ex. « Insérer » après l'avoir déjà vu) : on ne le double pas.
        if let last = entries.first, last.output == output, last.title == title { return }
        let app = NSWorkspace.shared.frontmostApplication.flatMap { app in
            app.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : app.localizedName
        }
        let entry = HistoryEntry(title: title, icon: icon, tint: tint,
                                 input: input.trimmingCharacters(in: .whitespacesAndNewlines),
                                 output: output, app: app, diffable: diffable)
        entries.insert(entry, at: 0)
        if entries.count > Self.limit { entries.removeLast(entries.count - Self.limit) }
        save()
    }

    func remove(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func clear() {
        entries = []
        save()
    }

    func search(_ query: String) -> [HistoryEntry] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return entries }
        return entries.filter {
            $0.output.localizedStandardContains(query) || $0.input.localizedStandardContains(query)
                || $0.title.localizedStandardContains(query) || ($0.app?.localizedStandardContains(query) ?? false)
        }
    }

    func showDemo(_ demoEntries: [HistoryEntry]) {
        demo = true
        entries = demoEntries
    }

    private func save() {
        guard !demo, let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }
}
