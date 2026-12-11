import SwiftUI

/// Les actions intelligentes proposées dans le panneau IA.
enum AIAction: String, CaseIterable, Identifiable {
    case correct, rephrase, professional, shorter, toEnglish, toFrench, summarize, explain

    var id: String { rawValue }

    var title: String {
        switch self {
        case .correct: "Corriger"
        case .rephrase: "Reformuler"
        case .professional: "Ton pro"
        case .shorter: "Raccourcir"
        case .toEnglish: "En anglais"
        case .toFrench: "En français"
        case .summarize: "Résumer"
        case .explain: "Expliquer"
        }
    }

    var progressTitle: String {
        switch self {
        case .correct: "Correction en cours"
        case .rephrase: "Reformulation en cours"
        case .professional: "Réécriture en cours"
        case .shorter: "Raccourcissement en cours"
        case .toEnglish, .toFrench: "Traduction en cours"
        case .summarize: "Résumé en cours"
        case .explain: "Explication en cours"
        }
    }

    var icon: String {
        switch self {
        case .correct: "checkmark.seal.fill"
        case .rephrase: "arrow.triangle.2.circlepath"
        case .professional: "briefcase.fill"
        case .shorter: "scissors"
        case .toEnglish: "globe.americas.fill"
        case .toFrench: "globe.europe.africa.fill"
        case .summarize: "text.alignleft"
        case .explain: "lightbulb.fill"
        }
    }

    var tint: Color {
        switch self {
        case .correct: .green
        case .rephrase: .blue
        case .professional: .indigo
        case .shorter: .orange
        case .toEnglish: .teal
        case .toFrench: .cyan
        case .summarize: .pink
        case .explain: .yellow
        }
    }

    /// Vrai si le résultat remplace le texte sélectionné ; sinon il s'affiche dans une carte.
    var replacesSelection: Bool {
        switch self {
        case .summarize, .explain: false
        default: true
        }
    }

    var instruction: String {
        switch self {
        case .correct:
            "Corrige toutes les fautes d'orthographe, de grammaire, de conjugaison, d'accord et de ponctuation. "
                + "Garde exactement la même langue, le même ton, le même sens et la même mise en forme. Ne change rien d'autre."
        case .rephrase:
            "Reformule le texte pour qu'il soit plus clair et plus fluide, dans la même langue, en gardant le sens."
        case .professional:
            "Réécris le texte dans un ton professionnel, clair et courtois, dans la même langue."
        case .shorter:
            "Raccourcis le texte en gardant l'essentiel du message, dans la même langue."
        case .toEnglish:
            "Traduis le texte en anglais naturel et correct."
        case .toFrench:
            "Traduis le texte en français naturel et correct."
        case .summarize:
            "Résume le texte en français, en quelques phrases claires (ou une courte liste à puces si c'est plus lisible)."
        case .explain:
            "Explique simplement, en français, ce que veut dire ce texte, comme à quelqu'un qui découvre le sujet."
        }
    }
}
