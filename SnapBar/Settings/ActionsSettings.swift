import SwiftUI

/// Onglet « Actions » : quelles actions afficher, dans quel ordre, et les actions IA personnalisées.
struct ActionsSettings: View {
    @Bindable private var store = ActionStore.shared
    @State private var editing: AIItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                title: String(localized: "Barre d'actions"),
                subtitle: String(localized: """
                Coche les actions à afficher et fais-les glisser pour changer l'ordre. Chacune \
                n'apparaît que quand elle a du sens (ex. « Couper » dans un champ modifiable).
                """)
            )
            List {
                ForEach($store.bar) { $entry in
                    BarEntryRow(entry: $entry)
                }
                .onMove { store.bar.move(fromOffsets: $0, toOffset: $1) }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            .frame(height: 220)

            HStack(alignment: .bottom) {
                SectionTitle(
                    title: String(localized: "Assistant IA"),
                    subtitle: String(
                        localized: "📌 Épingle une action pour l'avoir directement dans la barre (ex. « Corriger »)."
                    )
                )
                Spacer()
                Button {
                    editing = AIItem.newCustom()
                } label: {
                    Label("Nouvelle action IA", systemImage: "plus")
                }
            }
            List {
                ForEach($store.ai) { $item in
                    AIItemRow(item: $item) {
                        editing = item
                    } onDelete: {
                        store.delete(item)
                    }
                }
                .onMove { store.ai.move(fromOffsets: $0, toOffset: $1) }
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
        }
        .padding(20)
        .sheet(item: $editing) { item in
            AIActionEditor(item: item) { store.upsert($0) }
        }
    }
}

private struct SectionTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline)
            Text(subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct BarEntryRow: View {
    @Binding var entry: BarEntry

    var body: some View {
        HStack(spacing: 10) {
            Toggle("", isOn: $entry.enabled).labelsHidden()
            Image(systemName: entry.id.icon)
                .foregroundStyle(entry.id == .ai ? AnyShapeStyle(Theme.aiGradient) : AnyShapeStyle(entry.id.tint))
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.id.title)
                Text(entry.id.detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
        }
        .opacity(entry.enabled ? 1 : 0.55)
        .padding(.vertical, 2)
    }
}

private struct AIItemRow: View {
    @Binding var item: AIItem
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Toggle("", isOn: $item.enabled).labelsHidden()
            Image(systemName: item.icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(item.color.gradient))
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(item.title.isEmpty ? String(localized: "Sans nom") : item.title)
                    if !item.builtIn {
                        Text("Perso")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.purple.opacity(0.2)))
                    }
                }
                Text(item.instruction)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                item.pinned.toggle()
            } label: {
                Image(systemName: item.pinned ? "pin.fill" : "pin")
                    .foregroundStyle(item.pinned ? Color.accentColor : .secondary)
            }
            .buttonStyle(.borderless)
            .help(item.pinned ? "Retirer de la barre principale" : "Afficher dans la barre principale")
            if !item.builtIn {
                Button(action: onEdit) { Image(systemName: "pencil") }
                    .buttonStyle(.borderless)
                    .help("Modifier")
                Button(role: .destructive, action: onDelete) { Image(systemName: "trash") }
                    .buttonStyle(.borderless)
                    .help("Supprimer")
            }
            Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary)
        }
        .opacity(item.enabled ? 1 : 0.55)
        .padding(.vertical, 2)
    }
}

// MARK: - Éditeur d'action IA

struct AIActionEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var item: AIItem
    let onSave: (AIItem) -> Void

    private let icons = [
        "wand.and.stars", "sparkles", "envelope.fill", "bubble.left.and.bubble.right.fill", "text.quote",
        "list.bullet", "checklist", "lightbulb.fill", "graduationcap.fill", "briefcase.fill", "heart.fill",
        "face.smiling", "hand.thumbsup.fill", "exclamationmark.bubble.fill", "questionmark.circle.fill",
        "doc.text.fill", "number", "tablecells", "chevron.left.forwardslash.chevron.right", "terminal.fill",
        "globe", "character.bubble", "arrow.uturn.backward", "star.fill",
    ]

    private var canSave: Bool {
        !item.title.trimmingCharacters(in: .whitespaces).isEmpty
            && !item.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(item.color.gradient))
                        TextField("Nom", text: $item.title, prompt: Text("ex. Répondre poliment"))
                    }
                }

                Section {
                    TextEditor(text: $item.instruction)
                        .font(.body)
                        .frame(minHeight: 100)
                } header: {
                    Text("Instruction pour l'IA")
                } footer: {
                    Text(String(localized: """
                    Ex. « Rédige une réponse polie et brève à ce message, en français. » Le texte \
                    sélectionné est envoyé avec cette instruction.
                    """))
                }

                Section("Icône") {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(30), spacing: 6), count: 12), spacing: 6) {
                        ForEach(icons, id: \.self) { name in
                            Button {
                                item.icon = name
                            } label: {
                                Image(systemName: name)
                                    .frame(width: 28, height: 28)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(item.icon == name ? item.color.opacity(0.3) : .clear)
                                    )
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("Couleur") {
                    HStack(spacing: 10) {
                        ForEach(Palette.names, id: \.self) { name in
                            Circle()
                                .fill(Palette.color(name).gradient)
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle().strokeBorder(.primary, lineWidth: item.tint == name ? 2 : 0).padding(-4)
                                )
                                .onTapGesture { item.tint = name }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Résultat") {
                    Picker("", selection: $item.replaces) {
                        Text("Remplace le texte sélectionné").tag(true)
                        Text("S'affiche dans une carte (avec Copier)").tag(false)
                    }
                    .pickerStyle(.radioGroup)
                    .labelsHidden()
                    Toggle("Afficher directement dans la barre principale", isOn: $item.pinned)
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button("Annuler", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Enregistrer") {
                    item.title = item.title.trimmingCharacters(in: .whitespaces)
                    onSave(item)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
            .padding(14)
        }
        .frame(width: 500, height: 640)
    }
}
