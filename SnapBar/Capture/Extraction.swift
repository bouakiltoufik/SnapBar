import AppKit
import SwiftUI

/// Une information repérée dans un texte capturé : tableau, rendez-vous, téléphone, e-mail, adresse,
/// lien, numéro de dossier ou IBAN. Un clic la copie, l'ouvre ou l'ajoute au Calendrier.
struct ExtractedItem: Identifiable, Hashable {
    enum Kind: Hashable { case table, tableFile, event, phone, email, address, link, reference, iban }

    let kind: Kind
    let title: String
    let value: String
    var date: Date?
    var duration: TimeInterval = 0
    var table: [[String]]?

    var id: String { "\(kind)|\(value)" }

    var icon: String {
        switch kind {
        case .table: "tablecells.fill"
        case .tableFile: "arrow.up.forward.app.fill"
        case .event: "calendar.badge.plus"
        case .phone: "phone.fill"
        case .email: "envelope.fill"
        case .address: "mappin.and.ellipse"
        case .link: "link"
        case .reference: "number"
        case .iban: "building.columns.fill"
        }
    }

    var tint: Color {
        switch kind {
        case .table, .tableFile: .green
        case .event: .red
        case .phone: .mint
        case .email: .blue
        case .address: .orange
        case .link: .cyan
        case .reference: .indigo
        case .iban: .brown
        }
    }
}

enum Extractor {
    // MARK: - Repérage

    static func items(text: String, table: [[String]]?) -> [ExtractedItem] {
        var items: [ExtractedItem] = []
        if let table, let columns = table.first?.count {
            let rows = table.count
            items.append(ExtractedItem(
                kind: .table,
                title: String(localized: "Tableau \(rows) × \(columns) · copier pour Excel"),
                value: tsv(table),
                table: table
            ))
            items.append(ExtractedItem(
                kind: .tableFile,
                title: String(localized: "Ouvrir le tableau"),
                value: "fichier",
                table: table
            ))
        }
        let references = references(in: text)
        let referenceValues = Set(references.map(\.value))
        // Un numéro de dossier n'est pas un téléphone ; un vrai numéro a au moins 9 chiffres.
        items += detected(in: text).filter { item in
            item.kind != .phone || (item.value.filter(\.isNumber).count >= 9 && !referenceValues.contains(item.value))
        }
        items += references
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }.prefix(12).map(\.self)
    }

    private static func detected(in text: String) -> [ExtractedItem] {
        let types: NSTextCheckingResult.CheckingType = [.date, .phoneNumber, .address, .link]
        guard let detector = try? NSDataDetector(types: types.rawValue) else { return [] }
        let nsText = text as NSString
        var items: [ExtractedItem] = []
        var events = 0
        for match in detector.matches(in: text, range: NSRange(location: 0, length: nsText.length)) {
            let raw = nsText.substring(with: match.range).trimmingCharacters(in: .whitespacesAndNewlines)
            switch match.resultType {
            case .date:
                guard let date = match.date, events < 2 else { continue }
                events += 1
                items.append(ExtractedItem(kind: .event, title: String(localized: "Ajouter « \(eventLabel(date)) »"),
                                           value: sentence(around: match.range, in: nsText),
                                           date: date, duration: match.duration))
            case .phoneNumber:
                let number = match.phoneNumber ?? raw
                items.append(ExtractedItem(kind: .phone, title: number, value: number))
            case .address:
                items.append(ExtractedItem(kind: .address, title: raw.replacingOccurrences(of: "\n", with: ", "),
                                           value: raw.replacingOccurrences(of: "\n", with: ", ")))
            case .link:
                guard let url = match.url else { continue }
                if url.scheme == "mailto" {
                    let email = url.absoluteString.replacingOccurrences(of: "mailto:", with: "")
                    items.append(ExtractedItem(kind: .email, title: email, value: email))
                } else {
                    items.append(ExtractedItem(kind: .link, title: url.host() ?? raw, value: url.absoluteString))
                }
            default:
                break
            }
        }
        return items
    }

    /// Numéros de dossier, facture, commande… (« Réf. AB-12345 », « dossier n° 2024/0187 ») et IBAN.
    private static func references(in text: String) -> [ExtractedItem] {
        var items: [ExtractedItem] = []
        let keywords = #"(?i)\b(n°|no\.|num[ée]ro|number|r[ée]f(?:[ée]rence)?\.?|ref\.?|dossier|facture|commande|ticket|"#
            + #"contrat|contract|client|customer|devis|quote|sinistre|claim|bon|case|file|invoice|order)"#
            + #"\s*(?:n°|no\.?)?\s*[:#]?\s*([A-Z0-9][A-Z0-9\-/\.]{3,}[A-Z0-9])"#
        if let regex = try? NSRegularExpression(pattern: keywords) {
            let nsText = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: nsText.length)) {
                let number = nsText.substring(with: match.range(at: 2))
                guard number.contains(where: \.isNumber) else { continue }
                let label = nsText.substring(with: match.range(at: 1)).capitalized
                items.append(ExtractedItem(kind: .reference, title: "\(label) \(number)", value: number))
            }
        }
        let iban = #"\b[A-Z]{2}\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,4})?\b"#
        if let regex = try? NSRegularExpression(pattern: iban) {
            let nsText = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: nsText.length)) {
                let value = nsText.substring(with: match.range)
                guard value.filter(\.isNumber).count >= 10 else { continue }
                items.append(ExtractedItem(kind: .iban, title: "IBAN \(value.prefix(9))…", value: value))
            }
        }
        return items
    }

    // MARK: - Actions

    /// Exécute l'action ; renvoie le petit message à afficher (ex. « Copié »).
    @discardableResult
    static func perform(_ item: ExtractedItem) -> String {
        switch item.kind {
        case .table:
            copy(item.value, tabular: true)
            return String(localized: "Copié : colle-le dans Excel")
        case .tableFile:
            if let table = item.table, let url = writeCSV(table) { NSWorkspace.shared.open(url) }
            return String(localized: "Ouvert")
        case .event:
            if let url = writeICS(item) { NSWorkspace.shared.open(url) }
            return String(localized: "Envoyé au Calendrier")
        case .link:
            if let url = URL(string: item.value) { NSWorkspace.shared.open(url) }
            return String(localized: "Ouvert")
        case .phone, .email, .address, .reference, .iban:
            copy(item.value, tabular: false)
            return String(localized: "Copié")
        }
    }

    private static func copy(_ text: String, tabular: Bool) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        if tabular { pasteboard.setString(text, forType: .tabularText) }
    }

    private static func tsv(_ table: [[String]]) -> String {
        table.map { $0.joined(separator: "\t") }.joined(separator: "\n")
    }

    /// CSV « à la française » (séparateur ;, UTF-8 avec BOM) : Excel et Numbers l'ouvrent proprement.
    private static func writeCSV(_ table: [[String]]) -> URL? {
        let csv = table.map { row in
            row.map { cell in
                cell.contains(";") || cell.contains("\"") ? "\"" + cell
                    .replacingOccurrences(of: "\"", with: "\"\"") + "\"" : cell
            }.joined(separator: ";")
        }.joined(separator: "\r\n")
        let url = folder().appendingPathComponent(String(localized: "Tableau \(stamp()).csv"))
        guard (try? ("\u{FEFF}" + csv).write(to: url, atomically: true, encoding: .utf8)) != nil else { return nil }
        return url
    }

    /// Fichier .ics : Calendrier propose d'ajouter l'événement (sans permission à donner).
    private static func writeICS(_ item: ExtractedItem) -> URL? {
        guard let start = item.date else { return nil }
        let calendar = Calendar.current
        let allDay = calendar.component(.hour, from: start) == 0 && calendar.component(.minute, from: start) == 0
        let local = DateFormatter()
        local.locale = Locale(identifier: "en_US_POSIX")
        local.dateFormat = allDay ? "yyyyMMdd" : "yyyyMMdd'T'HHmmss"
        let utc = DateFormatter()
        utc.locale = Locale(identifier: "en_US_POSIX")
        utc.timeZone = TimeZone(identifier: "UTC")
        utc.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let end = allDay ? calendar.date(byAdding: .day, value: 1, to: start) ?? start
            : start.addingTimeInterval(item.duration > 0 ? item.duration : 3600)
        let summary = item.value.count > 70 ? String(item.value.prefix(70)) + "…" : item.value
        let dateKind = allDay ? ";VALUE=DATE" : ""
        let lines = [
            "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//SnapBar//FR", "BEGIN:VEVENT",
            "UID:\(UUID().uuidString)@snapbar", "DTSTAMP:\(utc.string(from: Date()))",
            "DTSTART\(dateKind):\(local.string(from: start))", "DTEND\(dateKind):\(local.string(from: end))",
            "SUMMARY:\(icsEscape(summary))", "DESCRIPTION:\(icsEscape(item.value))",
            "END:VEVENT", "END:VCALENDAR",
        ]
        let url = folder().appendingPathComponent(String(localized: "Rendez-vous \(stamp()).ics"))
        guard (try? lines.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)) != nil
        else { return nil }
        return url
    }

    // MARK: - Outils

    private static func icsEscape(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    private static func folder() -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SnapBar", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func stamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return formatter.string(from: Date())
    }

    private static func eventLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        let calendar = Calendar.current
        let hasTime = calendar.component(.hour, from: date) != 0 || calendar.component(.minute, from: date) != 0
        formatter.setLocalizedDateFormatFromTemplate(hasTime ? "EEEdMMMHHmm" : "EEEdMMM")
        return formatter.string(from: date)
    }

    /// La phrase qui contient la date : sert de titre à l'événement.
    private static func sentence(around range: NSRange, in text: NSString) -> String {
        let stops = CharacterSet(charactersIn: ".!?\n")
        var start = range.location
        while start > 0, let scalar = UnicodeScalar(text.character(at: start - 1)), !stops.contains(scalar) {
            start -= 1
        }
        var end = range.location + range.length
        while end < text.length, let scalar = UnicodeScalar(text.character(at: end)), !stops.contains(scalar) {
            end += 1
        }
        let sentence = text.substring(with: NSRange(location: start, length: end - start))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return sentence.isEmpty ? String(localized: "Rendez-vous") : sentence
    }
}
