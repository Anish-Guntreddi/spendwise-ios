import SwiftUI
import SwiftData

// MARK: - BudgetRow

private struct BudgetRow: View {
    let budget: Budget

    private var calendar: Calendar { .current }

    private var spent: Decimal {
        guard let category = budget.category else { return .zero }
        let entries = category.transactions.map { (amount: $0.amount, date: $0.date) }
        return BudgetMath.spent(entries, year: budget.year, month: budget.month, calendar: calendar)
    }

    private var progress: Double {
        BudgetMath.progress(spent: spent, limit: budget.limit)
    }

    private var remaining: Decimal {
        BudgetMath.remaining(spent: spent, limit: budget.limit)
    }

    private var categoryColor: Color {
        Color(hex: budget.category?.colorHex ?? "#5E81AC")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(categoryColor)
                        .frame(width: 36, height: 36)
                    Image(systemName: budget.category?.symbolName ?? "tag.fill")
                        .foregroundStyle(.white)
                        .font(.system(size: 14, weight: .semibold))
                }

                Text(budget.category?.name ?? "Unknown")
                    .font(.body.weight(.medium))

                Spacer()

                if remaining < 0 {
                    Text("\((-remaining).currencyString) over")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.red)
                } else {
                    Text("\(remaining.currencyString) left")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: min(progress, 1.0))
                .tint(progress >= 1.0 ? .red : categoryColor)

            Text("\(spent.currencyString) of \(budget.limit.currencyString)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - BudgetListView

struct BudgetListView: View {
    @Query private var budgets: [Budget]
    @Environment(\.modelContext) private var modelContext

    @State private var displayedMonth: Date = .now
    @State private var showingAddSheet = false

    private var calendar: Calendar { .current }

    private var displayedYear: Int {
        calendar.component(.year, from: displayedMonth)
    }

    private var displayedMonthInt: Int {
        calendar.component(.month, from: displayedMonth)
    }

    private var monthBudgets: [Budget] {
        budgets.filter { $0.year == displayedYear && $0.month == displayedMonthInt }
    }

    var body: some View {
        NavigationStack {
            Group {
                if monthBudgets.isEmpty {
                    ContentUnavailableView(
                        "No Budgets This Month",
                        systemImage: "chart.bar.doc.horizontal",
                        description: Text("Add a budget to start tracking.")
                    )
                } else {
                    List {
                        ForEach(monthBudgets) { budget in
                            BudgetRow(budget: budget)
                        }
                        .onDelete(perform: deleteBudgets)
                    }
                }
            }
            .navigationTitle("Budgets")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 12) {
                        Button {
                            stepMonth(by: -1)
                        } label: {
                            Image(systemName: "chevron.left")
                        }

                        Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                            .font(.headline)

                        Button {
                            stepMonth(by: 1)
                        } label: {
                            Image(systemName: "chevron.right")
                        }
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("Add Budget", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                BudgetFormView(month: displayedMonth)
            }
        }
    }

    private func stepMonth(by value: Int) {
        if let newDate = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = newDate
        }
    }

    private func deleteBudgets(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(monthBudgets[index])
        }
        try? modelContext.save()
    }
}

#Preview {
    let container = SharedStore.makeInMemoryContainer()
    SeedData.seed(context: container.mainContext)
    return BudgetListView()
        .modelContainer(container)
}
