import SwiftUI

// MARK: - Racine

/// Contenu de la fenêtre « Écrire » : en-tête, zone de travail, raccourcis en bas.
struct ComposeRootView: View {
    let model: ComposeModel
    let onSizeChange: (CGSize) -> Void

    @Environment(\.colorScheme) private var colorScheme
    private let radius: CGFloat = 18

    var body: some View {
        VStack(spacing: 0) {
            ComposeHeader(model: model)
            Rectangle().fill(.primary.opacity(0.08)).frame(height: 1)
            content
            ComposeFooter(model: model)
        }
        .frame(width: 640)
        .background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(colorScheme == .dark ? Color(white: 0.11).opacity(0.8) : Color.white.opacity(0.75))
        )
        .background(VisualEffectBackground(cornerRadius: radius))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
        )
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGSize.self, of: \.size) { onSizeChange($0) }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .editing, .loading:
            ComposeEditing(model: model)
        case let .result(result):
            ComposeResultView(model: model, result: result)
        case let .drafts(drafts):
            DraftsView(model: model, drafts: drafts)
        case .history:
            HistoryView(model: model)
        case let .error(message):
            ComposeErrorView(model: model, message: message)
        }
    }
}

// MARK: - En-tête

private struct ComposeHeader: View {
    let model: ComposeModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.aiGradient)
            ModeSwitch(model: model)
            Spacer()
            HistoryButton(model: model)
            Text(model.providerName)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(.primary.opacity(0.07)))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}

/// Choix Écrire / Demander (⇥ pour basculer).
private struct ModeSwitch: View {
    let model: ComposeModel
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            segment(.write, title: String(localized: "Écrire"), icon: "pencil.line")
            segment(.ask, title: String(localized: "Demander"), icon: "bubble.left.and.text.bubble.right")
            segment(.reply, title: String(localized: "Répondre"), icon: "arrowshape.turn.up.left")
        }
        .padding(2)
        .background(Capsule().fill(.primary.opacity(0.07)))
    }

    private func segment(_ mode: ComposeModel.Mode, title: String, icon: String) -> some View {
        let selected = model.mode == mode
        return Button {
            if !selected { model.setMode(mode) }
        } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background {
                    if selected {
                        Capsule().fill(.primary.opacity(0.12))
                            .matchedGeometryEffect(id: "mode", in: namespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Saisie

private struct ComposeEditing: View {
    @Bindable var model: ComposeModel

    var body: some View {
        if model.mode == .reply {
            ReplyEditing(model: model)
        } else {
            editing
        }
    }

    private var editing: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let notice = model.notice, model.mode == .write {
                Label(notice, systemImage: "text.viewfinder")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.teal.opacity(0.16)))
            }
            if !model.extracted.isEmpty, model.mode == .write {
                ExtractionStrip(model: model)
            }
            if model.mode == .write {
                GrowingEditor(
                    text: $model.text,
                    placeholder: String(localized: "Écris ou colle ton texte…"),
                    focusToken: model.focusToken
                )
            } else {
                GrowingEditor(
                    text: $model.prompt,
                    placeholder: String(
                        localized: "Demande quelque chose… ex. « Rédige un mail pour décaler la réunion à jeudi »"
                    ),
                    focusToken: model.focusToken
                )
            }

            if case let .loading(title) = model.phase {
                LoadingRow(title: title, provider: model.providerName)
                if !model.partial.isEmpty {
                    ScrollViewReader { proxy in
                        ScrollView {
                            Text(model.partial)
                                .font(.system(size: 15))
                                .lineSpacing(4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .id("partial")
                        }
                        .frame(maxHeight: 300)
                        .fixedSize(horizontal: false, vertical: true)
                        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.primary.opacity(0.05)))
                        .onChange(of: model.partial) { proxy.scrollTo("partial", anchor: .bottom) }
                    }
                }
            } else if model.mode == .write {
                ActionGrid(columns: 3) {
                    ForEach(Array(model.actions.enumerated()), id: \.element.id) { index, item in
                        ActionChip(item: item, shortcut: index == 0 ? "⌘↩" : "⌘\(index + 1)", primary: index == 0) {
                            model.run(item)
                        }
                    }
                }
            } else {
                HStack {
                    Spacer()
                    Button(action: model.ask) {
                        Label("Envoyer", systemImage: "arrow.up")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Theme.accentGradient))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .disabled(model.isLoading)
    }
}

/// Champ de texte multiligne qui grandit avec son contenu (jusqu'à une limite, puis défile).
struct GrowingEditor: View {
    @Binding var text: String
    let placeholder: String
    /// Change → le champ prend le focus (nil : jamais automatiquement).
    let focusToken: Int?
    var minHeight: CGFloat = 72
    var maxHeight: CGFloat = 300
    @FocusState private var focused: Bool

    var body: some View {
        // Texte invisible qui donne la hauteur voulue, limitée à 300 pt : au-delà, le champ défile.
        Text(text.isEmpty ? " " : text + " ")
            .font(.system(size: 15))
            .lineSpacing(3)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .frame(minHeight: minHeight, maxHeight: maxHeight, alignment: .top)
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .font(.system(size: 15))
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 5)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $text)
                        .font(.system(size: 15))
                        .lineSpacing(3)
                        .scrollContentBackground(.hidden)
                        .focused($focused)
                }
            }
            .clipped()
            .onChange(of: focusToken, initial: true) { if focusToken != nil { focused = true } }
    }
}

struct LoadingRow: View {
    let title: String
    let provider: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.aiGradient)
                .symbolEffect(.pulse, options: .repeating)
            Text(title + "…")
                .font(.system(size: 13, weight: .semibold))
            Text(provider)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Résultat

private struct ComposeResultView: View {
    @Bindable var model: ComposeModel
    let result: ComposeResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: result.icon)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(result.tint.gradient))
                Text(result.title)
                    .font(.system(size: 14, weight: .semibold))
                if result.diff != nil {
                    Text(result.changes == 0 ? String(localized: "Aucun changement")
                        : result
                        .changes == 1 ? String(localized: "1 modification") :
                        String(localized: "\(result.changes) modifications"))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if result.diff != nil {
                    Picker("", selection: $model.showDiff) {
                        Text("Texte final").tag(false)
                        Text("Différences").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
            }

            if let prompt = result.prompt {
                Label(prompt, systemImage: "text.bubble")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            ScrollView {
                Group {
                    if model.showDiff, let diff = result.diff {
                        Text(TextDiff.attributed(diff))
                    } else {
                        Text(result.output)
                    }
                }
                .font(.system(size: 15))
                .lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .frame(maxHeight: 300)
            .fixedSize(horizontal: false, vertical: true)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.primary.opacity(0.05)))

            if result.canRefine {
                ActionGrid(columns: 4) {
                    ForEach(Array(ComposeModel.refinements.enumerated()), id: \.element.id) { index, item in
                        ActionChip(item: item, shortcut: "⌘\(index + 1)", showsShortcut: false) { model.refine(item) }
                    }
                }
            }

            HStack(spacing: 8) {
                PillButton(title: String(localized: "Modifier"), icon: "pencil", action: model.editResult)
                PillButton(
                    title: model.copied ? String(localized: "Copié") : String(localized: "Copier"),
                    icon: model.copied ? "checkmark" : "doc.on.doc",
                    action: model.copyResult
                )
                if model.lastRequest != nil {
                    PillButton(title: String(localized: "Réessayer"), icon: "arrow.clockwise", action: model.retry)
                }
                Spacer()
                PillButton(
                    title: model.targetAppName.map { String(localized: "Insérer dans \($0)") } ?? String(localized: "Insérer"),
                    icon: "arrow.turn.down.left", prominent: true, action: model.insertResult
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }
}

private struct ComposeErrorView: View {
    let model: ComposeModel
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.orange)
                Text(message)
                    .font(.system(size: 13))
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Spacer()
                PillButton(title: String(localized: "Modifier"), icon: "pencil", action: model.editResult)
                PillButton(title: String(localized: "Réessayer"), icon: "arrow.clockwise", prominent: true, action: model.retry)
            }
        }
        .padding(16)
    }
}

// MARK: - Pied de fenêtre

private struct ComposeFooter: View {
    let model: ComposeModel

    private var hints: [String] {
        switch model.phase {
        case .editing:
            model.mode == .write
                ? [
                    String(localized: "⌘↩ corriger"),
                    String(localized: "⌘1–9 action"),
                    String(localized: "⌥↩ insérer tel quel"),
                    String(localized: "⇧↩ copier"),
                    String(localized: "↑ récents"),
                    String(localized: "⇥ mode"),
                    "esc",
                ]
                : model.mode == .ask
                ? [
                    String(localized: "↩ envoyer"),
                    String(localized: "⇧↩ nouvelle ligne"),
                    String(localized: "⇥ Répondre"),
                    String(localized: "esc fermer"),
                ]
                : [String(localized: "⌘↩ proposer 3 réponses"), String(localized: "⇥ Écrire"), String(localized: "esc fermer")]
        case .drafts:
            [
                String(localized: "↩ première"),
                String(localized: "⌘1–3 choisir"),
                String(localized: "⌘R 3 autres"),
                String(localized: "⌘E modifier"),
                String(localized: "esc fermer"),
            ]
        case .history:
            [
                String(localized: "↩ ouvrir le premier"),
                String(localized: "⌘1–9 ouvrir"),
                String(localized: "⌘C copier le premier"),
                String(localized: "⌘Y / esc retour"),
            ]
        case .loading:
            [String(localized: "esc annuler")]
        case let .result(result):
            (result.canRefine ? [String(localized: "⌘1–4 retouche")] : [])
                + [String(localized: "↩ insérer"), String(localized: "⌘C copier"), String(localized: "⌘E modifier")]
                + (model.lastRequest != nil ? [String(localized: "⌘R réessayer")] : [String(localized: "⌘Y historique")]) +
                [String(localized: "esc fermer")]
        case .error:
            [String(localized: "↩ réessayer"), String(localized: "⌘E modifier"), String(localized: "esc fermer")]
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ForEach(hints, id: \.self) { Text($0) }
            Spacer()
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.035))
    }
}

// MARK: - Disposition en lignes

/// Place les éléments côte à côte et passe à la ligne quand il n'y a plus de place.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].indices.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            let isFirst = rows[rows.count - 1].indices.isEmpty
            rows[rows.count - 1].indices.append(index)
            rows[rows.count - 1].width += isFirst ? size.width : size.width + spacing
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}
