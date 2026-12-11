import SwiftUI

/// Écran « Historique » de la fenêtre « Écrire » : recherche + liste des anciens résultats.
struct HistoryView: View {
    @Bindable var model: ComposeModel
    @FocusState private var searchFocused: Bool

    var body: some View {
        let results = model.historyResults
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Rechercher dans l'historique…", text: $model.historyQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($searchFocused)
                Text(countLabel(results.count))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.primary.opacity(0.06)))

            if results.isEmpty {
                empty
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(Array(results.prefix(100).enumerated()), id: \.element.id) { index, entry in
                            HistoryRow(model: model, entry: entry, shortcut: index < 9 ? "⌘\(index + 1)" : nil)
                        }
                    }
                }
                .frame(maxHeight: 400)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .onChange(of: model.focusToken, initial: true) { searchFocused = true }
    }

    private func countLabel(_ count: Int) -> String {
        count <= 1 ? String(localized: "\(count) résultat") : String(localized: "\(count) résultats")
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 22))
                .foregroundStyle(.tertiary)
            Text(model.historyQuery.isEmpty
                ? String(localized: "Rien pour l'instant : tes corrections, traductions et réponses apparaîtront ici.")
                : String(localized: "Aucun résultat pour « \(model.historyQuery) »."))
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }
}

private struct HistoryRow: View {
    let model: ComposeModel
    let entry: HistoryEntry
    let shortcut: String?
    @State private var hovering = false

    private var flashed: Bool { model.flashedItemID == entry.id.uuidString }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: entry.icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(entry.color.gradient))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(entry.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if hovering || flashed {
                        buttons
                    } else if let shortcut {
                        Text(shortcut)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                }
                Text(entry.output)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary.opacity(0.85))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(.primary.opacity(hovering ? 0.09 : 0.05)))
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onTapGesture { model.open(entry) }
        .onHover { hovering = $0 }
        .help(entry.input.isEmpty ? entry.output : String(localized: "À partir de : \(entry.input.prefix(300))"))
    }

    private var buttons: some View {
        HStack(spacing: 4) {
            if flashed {
                Label(model.flashMessage, systemImage: "checkmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.green)
            } else {
                iconButton("doc.on.doc", help: String(localized: "Copier")) { model.copy(entry) }
                iconButton("trash", help: String(localized: "Retirer de l'historique")) { ResultHistory.shared.remove(entry) }
            }
        }
    }

    private func iconButton(_ icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 20)
                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(.primary.opacity(0.08)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var subtitle: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = .current
        formatter.unitsStyle = .short
        let when = Date().timeIntervalSince(entry.date) < 60
            ? String(localized: "à l'instant") : formatter.localizedString(for: entry.date, relativeTo: Date())
        return [entry.app, when].compactMap(\.self).joined(separator: " · ")
    }
}

/// Horloge de l'en-tête : ouvre ou ferme l'historique (⌘Y).
struct HistoryButton: View {
    let model: ComposeModel
    @State private var hovering = false

    private var active: Bool {
        if case .history = model.phase { true } else { false }
    }

    var body: some View {
        Button(action: model.toggleHistory) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(active ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .frame(width: 28, height: 24)
                .background(Capsule().fill(.primary.opacity(active ? 0.14 : hovering ? 0.08 : 0)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help("Historique (⌘Y)")
        .disabled(model.isLoading)
    }
}
