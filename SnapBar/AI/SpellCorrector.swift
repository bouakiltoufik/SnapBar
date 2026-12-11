import AppKit

/// Correction orthographique hors ligne, avec le correcteur intégré à macOS (instantané, gratuit).
enum SpellCorrector {
    static func correct(_ text: String) -> String {
        let checker = NSSpellChecker.shared
        let length = (text as NSString).length
        let types = NSTextCheckingResult.CheckingType.spelling.rawValue
            | NSTextCheckingResult.CheckingType.correction.rawValue

        var orthography: NSOrthography?
        let results = checker.check(
            text,
            range: NSRange(location: 0, length: length),
            types: types,
            options: nil,
            inSpellDocumentWithTag: 0,
            orthography: &orthography,
            wordCount: nil
        )
        let language = orthography?.dominantLanguage

        // On remplace de la fin vers le début pour ne pas décaler les positions.
        let sorted = results.sorted {
            $0.range.location != $1.range.location
                ? $0.range.location > $1.range.location
                : $0.resultType == .correction
        }

        let output = NSMutableString(string: text)
        var lastStart = Int.max
        for result in sorted where NSMaxRange(result.range) <= lastStart {
            var replacement: String?
            switch result.resultType {
            case .correction:
                replacement = result.replacementString
            case .spelling:
                replacement = checker.guesses(
                    forWordRange: result.range, in: text, language: language, inSpellDocumentWithTag: 0
                )?.first
            default:
                break
            }
            if let replacement {
                output.replaceCharacters(in: result.range, with: replacement)
                lastStart = result.range.location
            }
        }
        return output as String
    }
}
