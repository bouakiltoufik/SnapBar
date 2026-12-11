import SwiftUI

/// Les actions de la barre principale.
enum BarActionID: String, Codable, CaseIterable, Identifiable {
    case copy, cut, paste, openLinks, email, define, reveal, search, translate, spelling, ai, compose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .copy: String(localized: "Copier")
        case .cut: String(localized: "Couper")
        case .paste: String(localized: "Coller")
        case .openLinks: String(localized: "Ouvrir")
        case .email: String(localized: "E-mail")
        case .define: String(localized: "Définir")
        case .reveal: String(localized: "Finder")
        case .search: String(localized: "Rechercher")
        case .translate: String(localized: "Traduire")
        case .spelling: String(localized: "Orthographe")
        case .ai: String(localized: "IA")
        case .compose: String(localized: "Écrire")
        }
    }

    var icon: String {
        switch self {
        case .copy: "doc.on.doc.fill"
        case .cut: "scissors"
        case .paste: "doc.on.clipboard.fill"
        case .openLinks: "safari.fill"
        case .email: "envelope.fill"
        case .define: "character.book.closed.fill"
        case .reveal: "folder.fill"
        case .search: "magnifyingglass"
        case .translate: "character.bubble.fill"
        case .spelling: "textformat.abc"
        case .ai: "sparkles"
        case .compose: "square.and.pencil"
        }
    }

    /// Couleur de l'icône (même style que les actions IA épinglées).
    var tint: Color {
        switch self {
        case .copy: .blue
        case .cut: .pink
        case .paste: .indigo
        case .openLinks: .cyan
        case .email: .blue
        case .define: .brown
        case .reveal: .cyan
        case .search: .purple
        case .translate: .teal
        case .spelling: .red
        case .ai: .purple
        case .compose: .orange
        }
    }

    /// Explication affichée dans les réglages (quand l'action apparaît, touches modificatrices).
    var detail: String {
        switch self {
        case .copy: String(localized: "⇧ : copie en texte brut")
        case .cut: String(localized: "Dans un champ modifiable · ⇧ : texte brut")
        case .paste: String(localized: "Si le presse-papiers contient du texte · ⇧ : sans mise en forme")
        case .openLinks: String(localized: "Liens dans la sélection · ⇧ : en arrière-plan · ⌥ : copier les liens")
        case .email: String(localized: "Adresse e-mail sélectionnée")
        case .define: String(localized: "Mot du dictionnaire · ⇧ : copier la définition")
        case .reveal: String(localized: "Chemin de fichier ou de dossier")
        case .search: String(localized: "⇧ : en arrière-plan · ⌥ : expression exacte")
        case .translate: String(localized: "Avec ton modèle IA, dans la barre · ⇧ : dans le navigateur")
        case .spelling: String(localized: "Correcteur de macOS, hors ligne · ⇧ : copier la correction")
        case .ai: String(localized: "Ouvre le panneau de l'assistant IA")
        case .compose: String(localized: "Ouvre la sélection dans la fenêtre « Écrire » (⌃⌘E) pour la retravailler")
        }
    }
}

struct BarEntry: Codable, Hashable, Identifiable {
    var id: BarActionID
    var enabled = true
}

/// Une action IA : intégrée ou créée par l'utilisateur.
struct AIItem: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var icon: String
    var tint: String
    var instruction: String
    /// Vrai : le résultat remplace la sélection. Faux : il s'affiche dans une carte.
    var replaces: Bool
    var builtIn = false
    var enabled = true
    /// Affichée directement dans la barre principale.
    var pinned = false

    var color: Color { Palette.color(tint) }

    static func newCustom() -> AIItem {
        AIItem(
            id: "custom.\(UUID().uuidString)", title: "", icon: "wand.and.stars", tint: "purple",
            instruction: "", replaces: false
        )
    }

    static let builtIns: [AIItem] = [
        AIItem(
            id: "ai.correct", title: String(localized: "Corriger"), icon: "checkmark.seal.fill", tint: "green",
            instruction: String(localized: """
            Corrige toutes les fautes d'orthographe, de grammaire, de conjugaison, d'accord et de \
            ponctuation. Garde exactement la même langue, le même ton, le même sens et la même mise \
            en forme. Ne change rien d'autre.
            """),
            replaces: true, builtIn: true, pinned: true
        ),
        AIItem(
            id: "ai.rephrase", title: String(localized: "Reformuler"), icon: "arrow.triangle.2.circlepath", tint: "blue",
            instruction: String(localized: """
            Reformule le texte pour qu'il soit plus clair et plus fluide, dans la même langue, en \
            gardant le sens.
            """),
            replaces: true, builtIn: true
        ),
        AIItem(
            id: "ai.reply", title: String(localized: "Répondre"), icon: "arrowshape.turn.up.left.fill", tint: "mint",
            instruction: String(localized: "Rédige une réponse courte et polie à ce message, dans sa langue."),
            replaces: false, builtIn: true
        ),
        AIItem(
            id: "ai.professional", title: String(localized: "Ton pro"), icon: "briefcase.fill", tint: "indigo",
            instruction: String(
                localized: "Réécris le texte dans un ton professionnel, clair et courtois, dans la même langue."
            ),
            replaces: true, builtIn: true
        ),
        AIItem(
            id: "ai.shorter", title: String(localized: "Raccourcir"), icon: "scissors", tint: "orange",
            instruction: String(localized: "Raccourcis le texte en gardant l'essentiel du message, dans la même langue."),
            replaces: true, builtIn: true
        ),
        AIItem(
            id: "ai.english", title: String(localized: "En anglais"), icon: "globe.americas.fill", tint: "teal",
            instruction: String(localized: "Traduis le texte en anglais naturel et correct."),
            replaces: true, builtIn: true
        ),
        AIItem(
            id: "ai.french", title: String(localized: "En français"), icon: "globe.europe.africa.fill", tint: "cyan",
            instruction: String(localized: "Traduis le texte en français naturel et correct."),
            replaces: true, builtIn: true
        ),
        AIItem(
            id: "ai.summarize", title: String(localized: "Résumer"), icon: "text.alignleft", tint: "pink",
            instruction: String(localized: """
            Résume le texte en français, en quelques phrases claires (ou une courte liste à puces si \
            c'est plus lisible).
            """),
            replaces: false, builtIn: true
        ),
        AIItem(
            id: "ai.explain", title: String(localized: "Expliquer"), icon: "lightbulb.fill", tint: "yellow",
            instruction: String(localized: """
            Explique simplement, en français, ce que veut dire ce texte, comme à quelqu'un qui \
            découvre le sujet.
            """),
            replaces: false, builtIn: true
        ),
    ]
}

/// Couleurs proposées pour les actions IA.
enum Palette {
    static let names = [
        "green", "mint", "teal", "cyan", "blue", "indigo", "purple", "pink", "red", "orange", "yellow", "brown",
    ]

    static func color(_ name: String) -> Color {
        switch name {
        case "green": .green
        case "mint": .mint
        case "teal": .teal
        case "cyan": .cyan
        case "indigo": .indigo
        case "purple": .purple
        case "pink": .pink
        case "red": .red
        case "orange": .orange
        case "yellow": .yellow
        case "brown": .brown
        default: .blue
        }
    }
}

/// Ordre et activation des actions, plus les actions IA personnalisées (enregistrés dans UserDefaults).
@Observable
final class ActionStore {
    static let shared = ActionStore()

    var bar: [BarEntry] { didSet { Self.save(bar, key: Self.barKey) } }
    var ai: [AIItem] { didSet { Self.save(ai, key: Self.aiKey) } }

    private static let barKey = "barActions"
    private static let aiKey = "aiActions"

    init() {
        // Barre : garde l'ordre enregistré, ajoute les actions nouvelles (avant « IA » ; « Écrire » en dernier).
        var bar = Self.load([BarEntry].self, key: Self.barKey) ?? []
        var seen = Set<BarActionID>()
        bar = bar.filter { seen.insert($0.id).inserted }
        for id in BarActionID.allCases where !seen.contains(id) {
            let index = bar.firstIndex { $0.id == .ai } ?? bar.endIndex
            bar.insert(BarEntry(id: id), at: id == .ai || id == .compose ? bar.endIndex : index)
        }
        self.bar = bar

        // IA : met à jour les actions intégrées (textes) en gardant les choix de l'utilisateur.
        var ai = (Self.load([AIItem].self, key: Self.aiKey) ?? []).compactMap { item -> AIItem? in
            guard item.builtIn else { return item }
            guard var fresh = AIItem.builtIns.first(where: { $0.id == item.id }) else { return nil }
            fresh.enabled = item.enabled
            fresh.pinned = item.pinned
            return fresh
        }
        for builtIn in AIItem.builtIns where !ai.contains(where: { $0.id == builtIn.id }) {
            ai.append(builtIn)
        }
        self.ai = ai
    }

    func upsert(_ item: AIItem) {
        if let index = ai.firstIndex(where: { $0.id == item.id }) {
            ai[index] = item
        } else {
            ai.append(item)
        }
    }

    func delete(_ item: AIItem) {
        ai.removeAll { $0.id == item.id && !$0.builtIn }
    }

    private static func load<T: Decodable>(_: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private static func save(_ value: some Encodable, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
