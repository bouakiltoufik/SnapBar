import Foundation

/// Une des réponses proposées par « Répondre ».
struct ReplyDraft: Identifiable, Equatable {
    let id: Int
    let label: String
    let text: String

    /// Découpe la réponse du modèle (« === Titre » puis le texte). Sans ce format, une seule réponse.
    /// Fonctionne aussi sur une réponse incomplète (pendant le flux).
    static func parse(_ raw: String) -> [ReplyDraft] {
        var drafts: [(label: String, lines: [String])] = []
        var preamble: [String] = []
        for line in raw.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("===") {
                var label = String(trimmed.drop(while: { $0 == "=" || $0 == " " }))
                label = label.trimmingCharacters(in: CharacterSet(charactersIn: " :*#-«»\"").union(.whitespaces))
                drafts.append((label.isEmpty ? String(localized: "Réponse \(drafts.count + 1)") : label, []))
            } else if drafts.isEmpty {
                preamble.append(line)
            } else {
                drafts[drafts.count - 1].lines.append(line)
            }
        }
        if drafts.isEmpty {
            let text = preamble.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? [] : [ReplyDraft(id: 0, label: String(localized: "Réponse"), text: text)]
        }
        return drafts.enumerated().compactMap { index, draft in
            let text = draft.lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return ReplyDraft(id: index, label: String(draft.label.prefix(30)), text: text)
        }
    }
}
