import SwiftUI
import SwiftData
import WidgetKit

// MARK: - TransactionRow

private struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(transaction.category.map { Color(hex: $0.colorHex) } ?? Color.gray)
                    .frame(width: 40, height: 40)
                Image(systemName: transaction.category?.symbolName ?? "questionmark")
                    .foregroundStyle(.white)
                    .font(.system(size: 16, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.category?.name ?? "Uncategorized")
                    .font(.body)
                if !transaction.note.isEmpty {
                    Text(transaction.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text(transaction.amount.currencyString)
                .font(.body.monospacedDigit())
                .foregroundStyle(transaction.amount < 0 ? .red : .primary)
        }
    }
}

// MARK: - TransactionListView

struct TransactionListView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Environment(\.modelContext) private var modelContext

    @State private var searchText = ""
    @State private var showingAddSheet = false
    @State private var editingTransaction: Transaction?

    private var filtered: [Transaction] {
        guard !searchText.isEmpty else { return transactions }
        return transactions.filter { tx in
            tx.note.localizedStandardContains(searchText) ||
            (tx.category?.name.localizedStandardContains(searchText) ?? false)
        }
    }

    private var groupedByDay: [(key: Date, transactions: [Transaction])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filtered) { tx in
            calendar.startOfDay(for: tx.date)
        }
        return grouped
            .map { (key: $0.key, transactions: $0.value) }
            .sorted { $0.key > $1.key }
    }

    private var filteredTotal: Decimal {
        filtered.reduce(Decimal.zero) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            Group {
                if transactions.isEmpty {
                    ContentUnavailableView(
                        "No Transactions",
                        systemImage: "tray",
                        description: Text("Add your first expense with the + button.")
                    )
                } else if filtered.isEmpty {
                    ContentUnavailableView.search
                } else {
                    List {
                        ForEach(groupedByDay, id: \.key) { group in
                            Section {
                                ForEach(group.transactions) { transaction in
                                    Button {
                                        editingTransaction = transaction
                                    } label: {
                                        TransactionRow(transaction: transaction)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .onDelete { offsets in
                                    deleteTransactions(at: offsets, in: group.transactions)
                                }
                            } header: {
                                Text(group.key.formatted(.dateTime.day().month(.abbreviated).year()))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Transactions")
            .searchable(text: $searchText)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("Add Transaction", systemImage: "plus")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !filtered.isEmpty {
                    HStack {
                        Text("Total")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(filteredTotal.currencyString)
                            .font(.subheadline.monospacedDigit().bold())
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(.bar)
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                TransactionFormView()
            }
            .sheet(item: $editingTransaction) { transaction in
                TransactionFormView(transaction: transaction)
            }
        }
    }

    private func deleteTransactions(at offsets: IndexSet, in group: [Transaction]) {
        for index in offsets {
            let transaction = group[index]
            modelContext.delete(transaction)
        }
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

#Preview {
    let container = SharedStore.makeInMemoryContainer()
    SeedData.seed(context: container.mainContext)
    return TransactionListView()
        .modelContainer(container)
}
