import SwiftUI

// MARK: - Saisie du mode Répondre

/// Message reçu + consigne facultative, puis « Proposer 3 réponses ».
struct ReplyEditing: View {
    @Bindable var model: ComposeModel

    private var hasMessage: Bool {
        !model.replyMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FieldTitle(title: String(localized: "Message reçu"), icon: "tray.and.arrow.down")
            GrowingEditor(
                text: $model.replyMessage,
                placeholder: String(localized: "Colle le message auquel répondre, ou capture-le avec ⌃⌘T…"),
                focusToken: hasMessage ? nil : model.focusToken, minHeight: 54, maxHeight: 130
            )
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.primary.opacity(0.05)))

            FieldTitle(title: String(localized: "Ce que tu veux répondre (facultatif)"), icon: "text.bubble")
            GrowingEditor(
                text: $model.replyNote,
                placeholder: String(
                    localized: "ex. « oui, mais plutôt jeudi » — vide : 3 propositions (accepter, décliner, préciser)"
                ),
                focusToken: hasMessage ? model.focusToken : nil, minHeight: 26, maxHeight: 80
            )

            if case .loading = model.phase {
                LoadingRow(title: String(localized: "Rédaction des réponses"), provider: model.providerName)
                DraftCards(drafts: model.partialDrafts, enabled: false) { _ in }
            } else {
                HStack {
                    Spacer()
                    Button(action: model.generateReplies) {
                        HStack(spacing: 7) {
                            Image(systemName: "arrowshape.turn.up.left.fill")
                            Text("Proposer 3 réponses")
                            Text("⌘↩").opacity(0.75)
                        }
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.mint.gradient))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasMessage)
                    .opacity(hasMessage ? 1 : 0.5)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }
}

private struct FieldTitle: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
    }
}

// MARK: - Choix d'une réponse

struct DraftsView: View {
    let model: ComposeModel
    let drafts: [ReplyDraft]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: "arrowshape.turn.up.left.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.mint.gradient))
                Text(drafts.count > 1 ? String(localized: "\(drafts.count) réponses") : String(localized: "Réponse"))
                    .font(.system(size: 14, weight: .semibold))
                Text("choisis-en une")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            DraftCards(drafts: drafts, enabled: true, onChoose: model.choose)

            HStack(spacing: 8) {
                PillButton(title: String(localized: "Modifier"), icon: "pencil", action: model.editResult)
                PillButton(title: String(localized: "3 autres"), icon: "arrow.clockwise", action: model.retry)
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }
}

/// Les réponses proposées, l'une sous l'autre (aussi pendant leur arrivée).
struct DraftCards: View {
    let drafts: [ReplyDraft]
    let enabled: Bool
    let onChoose: (ReplyDraft) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(drafts.enumerated()), id: \.element.id) { index, draft in
                DraftCard(draft: draft, shortcut: "⌘\(index + 1)", enabled: enabled) { onChoose(draft) }
            }
        }
    }
}

private struct DraftCard: View {
    let draft: ReplyDraft
    let shortcut: String
    let enabled: Bool
    let action: () -> Void
    @State private var hovering = false

    private var tint: Color {
        let label = draft.label.lowercased()
        let yes = ["accept", "oui", "yes", "confirm", "sure"], no = ["décl", "decl", "refus", "non", "no ", "can't"]
        if yes.contains(where: label.contains) { return .green }
        if no.contains(where: label.contains) || label == "no" { return .red }
        return .orange
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Circle().fill(tint).frame(width: 7, height: 7)
                    Text(draft.label)
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    if enabled {
                        Text(shortcut)
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(draft.text.isEmpty ? "…" : draft.text)
                    .font(.system(size: 13.5))
                    .lineSpacing(2.5)
                    .lineLimit(6)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(.primary.opacity(hovering && enabled ? 0.1 : 0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(hovering && enabled ? tint.opacity(0.6) : .clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}
