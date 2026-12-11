import SwiftUI

/// Grille régulière de boutons d'action : colonnes de même largeur, alignées sur toute la largeur.
struct ActionGrid<Content: View>: View {
    let columns: Int
    @ViewBuilder let content: Content

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
            content
        }
    }
}

/// Bouton d'action IA : icône colorée, titre, raccourci aligné à droite.
struct ActionChip: View {
    let item: AIItem
    let shortcut: String
    var primary = false
    /// Petits boutons (retouches) : le raccourci passe dans l'infobulle pour laisser la place au titre.
    var showsShortcut = true
    let action: () -> Void

    @State private var hovering = false

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 9, style: .continuous) }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(RoundedRectangle(cornerRadius: 5.5, style: .continuous).fill(item.color.gradient))
                Text(item.title)
                    .font(.system(size: 12.5, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(1)
                Spacer(minLength: showsShortcut ? 4 : 0)
                if showsShortcut {
                    Text(shortcut)
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.leading, 7)
            .padding(.trailing, 10)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(shape.fill(primary
                    ? item.color.opacity(hovering ? 0.28 : 0.18)
                    : Color.primary.opacity(hovering ? 0.11 : 0.06)))
            .overlay(shape.strokeBorder(primary ? item.color.opacity(0.45) : Color.primary.opacity(0.06), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help("\(item.title) (\(shortcut))")
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}
