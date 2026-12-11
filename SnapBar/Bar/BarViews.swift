import AppKit
import SwiftUI

// MARK: - Racine

/// Contenu de la fenêtre flottante : fond flouté + l'écran correspondant au mode.
struct BarRootView: View {
    let model: BarModel
    let onSizeChange: (CGSize) -> Void

    @AppStorage(Prefs.barSize) private var barSize = "medium"
    @Environment(\.colorScheme) private var colorScheme
    private let radius: CGFloat = 14

    /// Voile posé sur le flou : garde la barre lisible même sur une page blanche (ou noire).
    private var tint: Color {
        colorScheme == .dark ? Color(white: 0.11).opacity(0.78) : Color.white.opacity(0.72)
    }

    var body: some View {
        content
            .id(model.mode.key)
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(tint)
            )
            .background(VisualEffectBackground(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
            )
            .fixedSize()
            .environment(\.barScale, Theme.scale(for: barSize))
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
    @Environment(\.barScale) private var scale

    var body: some View {
        let items = model.barItems
        HStack(spacing: 2) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if item.separatorBefore, index > 0 { BarDivider() }
                BarButton(
                    icon: item.icon, title: item.title, tint: item.tint, gradient: item.gradient,
                    focused: model.keyboardIndex == index, action: item.perform
                )
            }
        }
        .padding(5 * scale)
    }
}

struct BarButton: View {
    let icon: String
    let title: String
    var tint: Color?
    var gradient = false
    var focused = false
    let action: () -> Void

    @Environment(\.barScale) private var scale
    @State private var hovering = false

    private var iconStyle: AnyShapeStyle {
        if gradient { return AnyShapeStyle(Theme.aiGradient) }
        if let tint { return AnyShapeStyle(tint) }
        return AnyShapeStyle(.primary)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3 * scale) {
                Image(systemName: icon)
                    .font(.system(size: 14 * scale, weight: .semibold))
                    .foregroundStyle(iconStyle)
                    .frame(height: 17 * scale)
                Text(title)
                    .font(.system(size: 10.5 * scale, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .frame(minWidth: 52 * scale)
            .padding(.horizontal, 5 * scale)
            .padding(.vertical, 6 * scale)
            .contentShape(Rectangle())
        }
        .buttonStyle(HighlightStyle(hovering: hovering, focused: focused))
        .onHover { hovering = $0 }
    }
}

struct HighlightStyle: ButtonStyle {
    var hovering = false
    var focused = false
    var radius: CGFloat = 9

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill(pressed: configuration.isPressed))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Color.accentColor.opacity(focused ? 0.9 : 0), lineWidth: 1.5)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: hovering)
            .animation(.easeOut(duration: 0.12), value: focused)
    }

    private func fill(pressed: Bool) -> AnyShapeStyle {
        if focused { return AnyShapeStyle(Color.accentColor.opacity(0.28)) }
        return AnyShapeStyle(.primary.opacity(pressed ? 0.2 : hovering ? 0.1 : 0))
    }
}

struct BarDivider: View {
    @Environment(\.barScale) private var scale

    var body: some View {
        Rectangle()
            .fill(.primary.opacity(0.14))
            .frame(width: 1, height: 26 * scale)
            .padding(.horizontal, 3)
    }
}

// MARK: - Panneau IA

struct AIPanel: View {
    let model: BarModel
    @Environment(\.barScale) private var scale

    var body: some View {
        let items = model.aiItems
        let width = 148 * scale
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button(action: model.backToActions) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.primary.opacity(0.8))
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(HighlightStyle(radius: 6))

                Image(systemName: "sparkles")
                    .font(.system(size: 13 * scale, weight: .semibold))
                    .foregroundStyle(Theme.aiGradient)
                Text("Assistant IA")
                    .font(.system(size: 13 * scale, weight: .semibold))

                Spacer(minLength: 8)

                Text(model.providerName)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.primary.opacity(0.08)))
            }

            if items.isEmpty {
                Text("Aucune action IA activée.\nActive-les dans Réglages → Actions.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(width: width * 2 + 6, alignment: .leading)
            } else {
                LazyVGrid(
                    columns: [GridItem(.fixed(width), spacing: 6), GridItem(.fixed(width), spacing: 6)],
                    spacing: 6
                ) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        AITile(item: item, focused: model.keyboardActive && model.aiIndex == index) {
                            model.run(item)
                        }
                    }
                }
            }
        }
        .padding(10)
    }
}

struct AITile: View {
    let item: AIItem
    var focused = false
    let perform: () -> Void

    @Environment(\.barScale) private var scale
    @State private var hovering = false

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 9) {
                Image(systemName: item.icon)
                    .font(.system(size: 11 * scale, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24 * scale, height: 24 * scale)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(item.color.gradient))
                Text(item.title)
                    .font(.system(size: 12.5 * scale, weight: .medium))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(7)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(.primary.opacity(hovering ? 0.12 : 0.06))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(HighlightStyle(focused: focused))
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
                Text(provider)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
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
                if model.isStreaming {
                    ProgressView().controlSize(.mini)
                }
                Spacer()
                CloseButton(action: model.close)
            }

            Text(text)
                .font(.system(size: 13))
                .lineSpacing(3)
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(18)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.primary.opacity(0.06)))

            HStack(spacing: 8) {
                if model.keyboardActive {
                    Text(canReplace ? "↩ remplacer · ⌘C copier · esc" : "↩ copier · esc")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                PillButton(
                    title: model.justCopied ? String(localized: "Copié") : String(localized: "Copier"),
                    icon: model.justCopied ? "checkmark" : "doc.on.doc",
                    prominent: !canReplace
                ) { model.copyResult(text) }
                if canReplace {
                    PillButton(title: String(localized: "Remplacer"), icon: "arrow.left.arrow.right", prominent: true) {
                        model.replaceSelection(with: text)
                    }
                }
            }
            .disabled(model.isStreaming)
            .opacity(model.isStreaming ? 0.45 : 1)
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
                .foregroundStyle(prominent ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(
                        prominent
                            ? AnyShapeStyle(Theme.accentGradient.opacity(hovering ? 1 : 0.9))
                            : AnyShapeStyle(.primary.opacity(hovering ? 0.16 : 0.1))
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
                .foregroundStyle(.secondary)
                .frame(width: 20, height: 20)
                .background(Circle().fill(.primary.opacity(0.1)))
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
                .foregroundStyle(.primary.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            CloseButton(action: onClose)
        }
        .padding(12)
        .frame(width: 320)
    }
}
