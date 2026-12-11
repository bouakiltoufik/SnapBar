import SwiftUI

/// « Trouvé dans la capture » : une pastille par information repérée.
struct ExtractionStrip: View {
    let model: ComposeModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Trouvé dans la capture", systemImage: "sparkle.magnifyingglass")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 6) {
                ForEach(model.extracted) { item in
                    ExtractionChip(item: item, flash: model.flashedItemID == item.id ? model.flashMessage : nil) {
                        model.perform(item)
                    }
                }
            }
        }
    }
}

private struct ExtractionChip: View {
    let item: ExtractedItem
    let flash: String?
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: flash == nil ? item.icon : "checkmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(item.tint.gradient))
                Text(flash ?? item.title)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 260, alignment: .leading)
            }
            .padding(.leading, 4)
            .padding(.trailing, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(item.tint.opacity(hovering ? 0.26 : 0.15)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(item.value)
        .animation(.easeOut(duration: 0.12), value: hovering)
        .animation(.snappy(duration: 0.18), value: flash)
    }
}
