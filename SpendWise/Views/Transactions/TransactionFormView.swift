import SwiftUI
import SwiftData
import WidgetKit

struct TransactionFormView: View {
    private let existingTransaction: Transaction?

    @Query(sort: \SpendCategory.name) private var categories: [SpendCategory]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var amountText = ""
    @State private var date = Date.now
    @State private var note = ""
    @State private var selectedCategory: SpendCategory?

    init(transaction: Transaction? = nil) {
        existingTransaction = transaction
    }

    private var isEditing: Bool { existingTransaction != nil }

    private var parsedAmount: Decimal? {
        let value = Decimal(string: amountText, locale: Locale(identifier: "en_US_POSIX"))
        guard let value, value != 0 else { return nil }
        return value
    }

    private var canSave: Bool { parsedAmount != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Amount") {
                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                }

                Section("Details") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)

                    Picker("Category", selection: $selectedCategory) {
                        Text("None").tag(Optional<SpendCategory>.none)
                        ForEach(categories) { category in
                            Text(category.name).tag(Optional(category))
                        }
                    }

                    TextField("Note", text: $note)
                }

                if isEditing {
                    Section {
                        Button(role: .destructive) {
                            deleteTransaction()
                        } label: {
                            HStack {
                                Spacer()
                                Text("Delete Transaction")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Transaction" : "New Transaction")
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
                        saveTransaction()
                    }
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if let tx = existingTransaction {
                    amountText = "\(tx.amount)"
                    date = tx.date
                    note = tx.note
                    selectedCategory = tx.category
                }
            }
        }
    }

    private func saveTransaction() {
        guard let amount = parsedAmount else { return }

        let savedTransaction: Transaction
        let previousAmount: Decimal?

        if let existing = existingTransaction {
            previousAmount = existing.amount
            existing.amount = amount
            existing.date = date
            existing.note = note
            existing.category = selectedCategory
            savedTransaction = existing
        } else {
            previousAmount = nil
            let newTransaction = Transaction(
                amount: amount,
                date: date,
                note: note,
                category: selectedCategory
            )
            modelContext.insert(newTransaction)
            savedTransaction = newTransaction
        }

        try? modelContext.save()

        Task {
            await BudgetAlertCoordinator.transactionChanged(
                savedTransaction,
                previousAmount: previousAmount,
                context: modelContext
            )
        }

        dismiss()
    }

    private func deleteTransaction() {
        guard let existing = existingTransaction else { return }
        modelContext.delete(existing)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}

#Preview("Add") {
    TransactionFormView()
        .modelContainer(SharedStore.makeInMemoryContainer())
}

#Preview("Edit") {
    let container = SharedStore.makeInMemoryContainer()
    SeedData.seed(context: container.mainContext)
    let descriptor = FetchDescriptor<Transaction>()
    let transactions = (try? container.mainContext.fetch(descriptor)) ?? []
    return TransactionFormView(transaction: transactions.first)
        .modelContainer(container)
}
