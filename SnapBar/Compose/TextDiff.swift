import SwiftUI

/// Un morceau de texte dans une comparaison avant / après.
struct DiffSegment: Equatable {
    enum Kind { case same, removed, added }
    let kind: Kind
    let text: String
}

/// Comparaison mot à mot entre le texte d'origine et le texte proposé par l'IA.
enum TextDiff {
    /// Au-delà, la comparaison serait trop lente : on affiche seulement le texte final.
    private static let maxCells = 2_500_000

    static func segments(from old: String, to new: String) -> [DiffSegment]? {
        let a = tokens(old), b = tokens(new)
        guard a.count * b.count <= maxCells else { return nil }
        let n = a.count, m = b.count
        // lcs[i][j] = plus longue sous-suite commune entre a[i...] et b[j...]
        var lcs = [Int32](repeating: 0, count: (n + 1) * (m + 1))
        let width = m + 1
        if n > 0, m > 0 {
            for i in stride(from: n - 1, through: 0, by: -1) {
                for j in stride(from: m - 1, through: 0, by: -1) {
                    lcs[i * width + j] = a[i] == b[j]
                        ? lcs[(i + 1) * width + j + 1] + 1
                        : max(lcs[(i + 1) * width + j], lcs[i * width + j + 1])
                }
            }
        }
        var result: [DiffSegment] = []
        func append(_ kind: DiffSegment.Kind, _ text: String) {
            if let last = result.last, last.kind == kind {
                result[result.count - 1] = DiffSegment(kind: kind, text: last.text + text)
            } else {
                result.append(DiffSegment(kind: kind, text: text))
            }
        }
        var i = 0, j = 0
        while i < n || j < m {
            if i < n, j < m, a[i] == b[j] {
                append(.same, a[i]); i += 1; j += 1
            } else if j >= m || (i < n && lcs[(i + 1) * width + j] >= lcs[i * width + j + 1]) {
                append(.removed, a[i]); i += 1
            } else {
                append(.added, b[j]); j += 1
            }
        }
        return result
    }

    /// Nombre de modifications (groupes de suppressions / ajouts consécutifs).
    static func changeCount(_ segments: [DiffSegment]) -> Int {
        var count = 0, inChange = false
        for segment in segments {
            if segment.kind == .same {
                // Un simple espace entre deux changements ne les sépare pas.
                if !segment.text.trimmingCharacters(in: .whitespaces).isEmpty { inChange = false }
            } else if !inChange {
                count += 1
                inChange = true
            }
        }
        return count
    }

    /// Part du texte d'origine conservée (0 à 1) : sert à choisir l'affichage par défaut.
    static func similarity(_ segments: [DiffSegment]) -> Double {
        let same = segments.filter { $0.kind == .same }.reduce(0) { $0 + $1.text.count }
        let total = segments.filter { $0.kind != .added }.reduce(0) { $0 + $1.text.count }
        return total == 0 ? 0 : Double(same) / Double(total)
    }

    /// Texte mis en forme : supprimé barré en rouge, ajouté en vert.
    static func attributed(_ segments: [DiffSegment]) -> AttributedString {
        var result = AttributedString()
        for segment in segments {
            var part = AttributedString(segment.text)
            switch segment.kind {
            case .same:
                break
            case .removed:
                part.foregroundColor = .red
                part.strikethroughStyle = .single
                part.backgroundColor = Color.red.opacity(0.14)
            case .added:
                part.foregroundColor = .green
                part.backgroundColor = Color.green.opacity(0.16)
            }
            result += part
        }
        return result
    }

    /// Découpe en mots, espaces et signes de ponctuation.
    private static func tokens(_ text: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var currentIsWord = false
        func flush() {
            if !current.isEmpty { tokens.append(current) }
            current = ""
        }
        for char in text {
            let isWord = char.isLetter || char.isNumber || char == "'" || char == "’" || char == "-"
            if isWord {
                if !currentIsWord { flush() }
                current.append(char)
                currentIsWord = true
            } else if char.isWhitespace {
                if currentIsWord || (!current.isEmpty && !(current.last?.isWhitespace ?? false)) { flush() }
                current.append(char)
                currentIsWord = false
            } else {
                flush()
                tokens.append(String(char))
                currentIsWord = false
            }
        }
        flush()
        return tokens
    }
}
