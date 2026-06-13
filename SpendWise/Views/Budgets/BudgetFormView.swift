import SwiftUI
import SwiftData

struct BudgetFormView: View {
    private let targetYear: Int
    private let targetMonth: Int

    @Query(sort: \SpendCategory.name) private var categories: [SpendCategory]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedCategory: SpendCategory?
    @State private var limitText = ""
    @State private var alertThreshold: Double = 0.9

    init(month: Date) {
        let components = Calendar.current.dateComponents([.year, .month], from: month)
        targetYear = components.year ?? Calendar.current.component(.year, from: .now)
        targetMonth = components.month ?? Calendar.current.component(.month, from: .now)
    }

    private var parsedLimit: Decimal? {
        guard let value = Decimal(string: limitText, locale: Locale(identifier: "en_US_POSIX")),
              value > 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        selectedCategory != nil && parsedLimit != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    Picker("Category", selection: $selectedCategory) {
                        Text("Select…").tag(Optional<SpendCategory>.none)
                        ForEach(categories) { category in
                            Text(category.name).tag(Optional(category))
                        }
                    }
                }

                Section("Limit") {
                    TextField("Amount", text: $limitText)
                        .keyboardType(.decimalPad)
                }

                Section("Alert") {
                    HStack {
                        Text("Alert at")
                        Spacer()
                        Text(alertThreshold, format: .percent.precision(.fractionLength(0)))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $alertThreshold, in: 0.5...1.0, step: 0.05)
                }
            }
            .navigationTitle("New Budget")
            .navigationBarTitleDisplayMode(.inline)
            .presentationDetents([.medium])
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveBudget()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func saveBudget() {
        guard let category = selectedCategory, let limit = parsedLimit else { return }

        if let existing = category.budgets.first(where: { $0.year == targetYear && $0.month == targetMonth }) {
            existing.limit = limit
            existing.alertThreshold = alertThreshold
        } else {
            let budget = Budget(
                year: targetYear,
                month: targetMonth,
                limit: limit,
                alertThreshold: alertThreshold,
                category: category
            )
            modelContext.insert(budget)
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    BudgetFormView(month: .now)
        .modelContainer(SharedStore.makeInMemoryContainer())
}
