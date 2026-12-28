import AppKit
import SwiftUI

@MainActor
struct CategorySettingsView: View {
    @ObservedObject var store = TaskCategoryStore.shared
    @State private var newName = ""
    @State private var newColor = Color.blue

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !store.categories.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(store.categories) { category in
                            CategorySettingsRow(store: store, category: category)
                        }
                    }
                }
                .frame(height: min(CGFloat(store.categories.count) * 36 - 4, 180))
                .defaultScrollAnchor(.top)
                Divider().accessibilityHidden(true)
            }
            HStack(spacing: 8) {
                CategoryColorWell(label: "New category color", color: $newColor).compactSwatch()
                TextField("New category", text: $newName, prompt: Text("Category name"))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 6))
                    .onSubmit(addCategory)
                Button(action: addCategory) { Label("Add category", systemImage: "plus") }
                    .modifier(GlassControlStyle())
                    .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .help("Add category")
                    .accessibilityLabel("Add category")
            }
            .frame(minHeight: 32)
            Text("Deleting a category keeps its tasks without a category.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func addCategory() {
        guard let hex = TaskCategory.colorHex(from: newColor), store.add(name: newName, colorHex: hex) != nil else { return }
        newName = ""
    }
}

@MainActor
private struct CategorySettingsRow: View {
    @ObservedObject var store: TaskCategoryStore
    let category: TaskCategory
    @State private var name: String
    @State private var isConfirmingDelete = false
    @FocusState private var isNameFocused: Bool

    init(store: TaskCategoryStore, category: TaskCategory) {
        self.store = store
        self.category = category
        _name = State(initialValue: category.name)
    }

    var body: some View {
        HStack(spacing: 8) {
            CategoryColorWell(label: "Color for \(category.name)", color: Binding(
                get: { category.color },
                set: { if let hex = TaskCategory.colorHex(from: $0) { store.recolor(id: category.id, colorHex: hex) } }
            )).compactSwatch()
            TextField("Category name", text: $name)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(isNameFocused ? Color.accentColor.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 6))
                .focused($isNameFocused)
                .onSubmit(commitName)
                .onChange(of: isNameFocused) { _, focused in if !focused { commitName() } }
            Button {
                isConfirmingDelete = true
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
                    .frame(width: 25, height: 25)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Delete category \(category.name)")
            .accessibilityLabel("Delete category \(category.name)")
        }
        .frame(height: 32)
        .onDisappear(perform: commitName)
        .confirmationDialog("Delete category \(category.name)?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete category", role: .destructive) { store.remove(id: category.id) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its tasks will remain without a category.")
        }
    }

    private func commitName() {
        store.rename(id: category.id, name: name)
        if let saved = store.categories.first(where: { $0.id == category.id }) { name = saved.name }
    }
}

private struct CategoryColorWell: NSViewRepresentable {
    private static let diameter: CGFloat = 22
    var label: String
    @Binding var color: Color

    func compactSwatch() -> some View {
        frame(width: Self.diameter, height: Self.diameter)
            .clipShape(Circle())
            .overlay { Circle().strokeBorder(Color.primary.opacity(0.12)).allowsHitTesting(false) }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSColorWell, context: Context) -> CGSize? {
        CGSize(width: Self.diameter, height: Self.diameter)
    }

    func makeNSView(context: Context) -> NSColorWell {
        let well = NSColorWell(style: .minimal)
        well.supportsAlpha = false
        well.target = context.coordinator
        well.action = #selector(Coordinator.changeColor(_:))
        return well
    }

    func updateNSView(_ well: NSColorWell, context: Context) {
        context.coordinator.color = $color
        well.color = NSColor(color)
        well.setAccessibilityLabel(label)
        well.toolTip = label
    }

    func makeCoordinator() -> Coordinator { Coordinator(color: $color) }

    final class Coordinator: NSObject {
        var color: Binding<Color>

        init(color: Binding<Color>) { self.color = color }

        @objc func changeColor(_ sender: NSColorWell) {
            color.wrappedValue = Color(nsColor: sender.color)
        }
    }
}
