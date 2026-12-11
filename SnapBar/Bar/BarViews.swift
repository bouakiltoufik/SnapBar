import AppKit
import SwiftUI

// MARK: - Racine

/// Contenu de la fenêtre flottante : fond flouté sombre + l'écran correspondant au mode.
struct BarRootView: View {
    let model: BarModel
    let onSizeChange: (CGSize) -> Void

    private let radius: CGFloat = 14

    var body: some View {
        content
            .id(model.mode.key)
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
            .background(VisualEffectBackground(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(.white.opacity(0.14), lineWidth: 0.5)
            )
            .fixedSize()
            .environment(\.colorScheme, .dark)
            .onGeometryChange(for: CGSize.self, of: \.size) { onSizeChange($0) }
    }

    @ViewBuilder private var content: some View {
        switch model.mode {
        case .actions:
            ActionsRow(model: model)
        case .ai:
            AIPanel(model: model)
        case let .loading(header):
            LoadingView(header: header, provider: model.providerName) { model.close() }
        case let .result(header, text, canReplace):
            ResultCard(model: model, header: header, text: text, canReplace: canReplace)
        case let .message(text):
            ToastView(text: text)
        case let .error(text):
            ErrorView(text: text) { model.close() }
        }
    }
}

// MARK: - Barre principale

struct ActionsRow: View {
    let model: BarModel

    var body: some View {
        HStack(spacing: 2) {
            BarButton(icon: "doc.on.doc", title: "Copier", action: model.copy)
            if model.selection.isEditable {
                BarButton(icon: "scissors", title: "Couper", action: model.cut)
                BarButton(icon: "doc.on.clipboard", title: "Coller", action: model.paste)
            }
            if model.detectedURL != nil {
                BarButton(icon: "safari", title: "Ouvrir", action: model.openLink)
            }

            BarDivider()

            BarButton(icon: "magnifyingglass", title: "Rechercher", action: model.search)
            BarButton(icon: "character.bubble", title: "Traduire", action: model.translate)
            BarButton(icon: "textformat.abc", title: "Orthographe", action: model.spellCheck)

            BarDivider()

            BarButton(icon: "sparkles", title: "IA", gradient: true, action: model.showAI)
        }
        .padding(5)
    }
}

struct BarButton: View {
    let icon: String
    let title: String
    var gradient = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(gradient ? AnyShapeStyle(Theme.aiGradient) : AnyShapeStyle(.white))
                    .frame(height: 17)
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .frame(minWidth: 52)
            .padding(.horizontal, 5)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(HighlightStyle(hovering: hovering))
        .onHover { hovering = $0 }
    }
}

struct HighlightStyle: ButtonStyle {
    var hovering = false
    var radius: CGFloat = 9

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.white.opacity(configuration.isPressed ? 0.22 : hovering ? 0.11 : 0))
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

struct BarDivider: View {
    var body: some View {
        Rectangle()
            .fill(.white.opacity(0.14))
            .frame(width: 1, height: 26)
            .padding(.horizontal, 3)
    }
}

// MARK: - Panneau IA

struct AIPanel: View {
    let model: BarModel

    private let columns = [GridItem(.fixed(148), spacing: 6), GridItem(.fixed(148), spacing: 6)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button(action: model.backToActions) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(HighlightStyle(radius: 6))

                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.aiGradient)
                Text("Assistant IA")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)

                Spacer(minLength: 8)

                Text(model.providerName)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.white.opacity(0.08)))
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(AIAction.allCases) { action in
                    AITile(action: action) { model.run(action) }
                }
            }
        }
        .padding(10)
    }
}

struct AITile: View {
    let action: AIAction
    let perform: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 9) {
                Image(systemName: action.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(action.tint.gradient)
                    )
                Text(action.title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(7)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(.white.opacity(hovering ? 0.12 : 0.06))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(HighlightStyle(hovering: false))
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

// MARK: - Chargement

struct LoadingView: View {
    let header: BarHeader
    let provider: String
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 11) {
            ZStack {
                Circle().fill(header.tint.opacity(0.18))
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.aiGradient)
                    .symbolEffect(.pulse, options: .repeating)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(header.title + "…")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text(provider)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            CloseButton(action: onCancel)
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .frame(width: 270)
    }
}

// MARK: - Carte de résultat

struct ResultCard: View {
    let model: BarModel
    let header: BarHeader
    let text: String
    let canReplace: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: header.icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(header.tint.gradient))
                Text(header.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                CloseButton(action: model.close)
            }

            Text(text)
                .font(.system(size: 13))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(18)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(.white.opacity(0.06))
                )

            HStack(spacing: 8) {
                Spacer()
                PillButton(
                    title: model.justCopied ? "Copié" : "Copier",
                    icon: model.justCopied ? "checkmark" : "doc.on.doc",
                    prominent: !canReplace
                ) { model.copyResult(text) }
                if canReplace {
                    PillButton(title: "Remplacer", icon: "arrow.left.arrow.right", prominent: true) {
                        model.replaceSelection(with: text)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 400)
    }
}

struct PillButton: View {
    let title: String
    let icon: String
    var prominent = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(
                        prominent
                            ? AnyShapeStyle(Theme.accentGradient.opacity(hovering ? 1 : 0.9))
                            : AnyShapeStyle(.white.opacity(hovering ? 0.16 : 0.1))
                    )
                )
                .contentShape(Capsule())
        }
        .buttonStyle(HighlightStyle(radius: 20))
        .onHover { hovering = $0 }
    }
}

struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 20, height: 20)
                .background(Circle().fill(.white.opacity(0.1)))
                .contentShape(Circle())
        }
        .buttonStyle(HighlightStyle(radius: 10))
    }
}

// MARK: - Messages

struct ToastView: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15))
                .foregroundStyle(.green)
                .symbolEffect(.bounce, value: text)
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

struct ErrorView: View {
    let text: String
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15))
                .foregroundStyle(.orange)
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            CloseButton(action: onClose)
        }
        .padding(12)
        .frame(width: 320)
    }
}
