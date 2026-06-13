import SwiftUI
import SwiftData

// MARK: - CategoryFormView

private struct CategoryFormView: View {
    @Query(sort: \SpendCategory.name) private var existingCategories: [SpendCategory]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedSymbol = "tag.fill"
    @State private var selectedColorHex = "#5E81AC"

    private let symbolOptions = [
        "cart.fill", "fork.knife", "car.fill", "popcorn.fill",
        "bolt.fill", "bag.fill", "house.fill", "cross.case.fill",
        "pawprint.fill", "gift.fill", "airplane", "gamecontroller.fill",
    ]

    private let colorOptions = [
        "#A3BE8C", "#D08770", "#5E81AC", "#B48EAD",
        "#EBCB8B", "#BF616A", "#88C0D0", "#81A1C1",
    ]

    private var isDuplicateName: Bool {
        let lower = name.lowercased()
        return existingCategories.contains { $0.name.lowercased() == lower }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !isDuplicateName
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Category name", text: $name)
                }

                Section("Symbol") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(symbolOptions, id: \.self) { symbol in
                            Button {
                                selectedSymbol = symbol
                            } label: {
                                Image(systemName: symbol)
                                    .font(.system(size: 22))
                                    .frame(width: 40, height: 40)
                                    .foregroundStyle(selectedSymbol == symbol ? .white : .primary)
                                    .background(
                                        Circle()
                                            .fill(selectedSymbol == symbol ? Color(hex: selectedColorHex) : Color.secondary.opacity(0.15))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                        ForEach(colorOptions, id: \.self) { hex in
                            Button {
                                selectedColorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 32, height: 32)
                                    .overlay {
                                        if selectedColorHex == hex {
                                            Circle()
                                                .strokeBorder(.white, lineWidth: 2)
                                                .padding(2)
                                        }
                                    }
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .presentationDetents([.medium, .large])
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCategory()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveCategory() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty, !isDuplicateName else { return }
        let category = SpendCategory(
            name: trimmedName,
            symbolName: selectedSymbol,
            colorHex: selectedColorHex
        )
        modelContext.insert(category)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - CategoryManagerView

struct CategoryManagerView: View {
    @Query(sort: \SpendCategory.name) private var categories: [SpendCategory]
    @Environment(\.modelContext) private var modelContext

    @State private var showingAddSheet = false

    var body: some View {
        Group {
            if categories.isEmpty {
                ContentUnavailableView(
                    "No Categories",
                    systemImage: "tag",
                    description: Text("Add a category with the + button.")
                )
            } else {
                List {
                    ForEach(categories) { category in
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color(hex: category.colorHex))
                                    .frame(width: 36, height: 36)
                                Image(systemName: category.symbolName)
                                    .foregroundStyle(.white)
                                    .font(.system(size: 14, weight: .semibold))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.name)
                                    .font(.body)
                                Text("\(category.transactions.count) transaction\(category.transactions.count == 1 ? "" : "s")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete(perform: deleteCategories)
                }
            }
        }
        .navigationTitle("Categories")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Add Category", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            CategoryFormView()
        }
    }

    private func deleteCategories(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(categories[index])
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        CategoryManagerView()
    }
    .modelContainer({
        let container = SharedStore.makeInMemoryContainer()
        SeedData.seed(context: container.mainContext)
        return container
    }())
}
