import SwiftData
import SwiftUI
import WidgetKit

struct BudgetEntry: TimelineEntry {
    struct Item: Identifiable {
        var id: String { name }
        let name: String
        let colorHex: String
        let spent: Decimal
        let limit: Decimal
    }

    let date: Date
    let monthTotal: Decimal
    let items: [Item]

    static let placeholder = BudgetEntry(
        date: .now,
        monthTotal: 423.50,
        items: [
            Item(name: "Groceries", colorHex: "#A3BE8C", spent: 180, limit: 450),
            Item(name: "Dining", colorHex: "#D08770", spent: 95, limit: 200),
            Item(name: "Transport", colorHex: "#5E81AC", spent: 60, limit: 150),
        ]
    )
}

struct BudgetTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> BudgetEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (BudgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BudgetEntry>) -> Void) {
        let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        completion(Timeline(entries: [loadEntry()], policy: .after(refresh)))
    }

    private func loadEntry() -> BudgetEntry {
        let container = SharedStore.makeContainer()
        let context = ModelContext(container)
        let components = Calendar.current.dateComponents([.year, .month], from: .now)
        guard let year = components.year, let month = components.month else {
            return .placeholder
        }

        let transactions = (try? context.fetch(FetchDescriptor<Transaction>())) ?? []
        let monthTotal = transactions
            .filter { BudgetMath.isIn($0.date, year: year, month: month) }
            .reduce(Decimal.zero) { $0 + $1.amount }

        let budgets = (try? context.fetch(FetchDescriptor<Budget>())) ?? []
        let items = budgets
            .filter { $0.year == year && $0.month == month }
            .compactMap { budget -> BudgetEntry.Item? in
                guard let category = budget.category else { return nil }
                let entries = category.transactions.map { (amount: $0.amount, date: $0.date) }
                let spent = BudgetMath.spent(entries, year: year, month: month)
                return BudgetEntry.Item(
                    name: category.name,
                    colorHex: category.colorHex,
                    spent: spent,
                    limit: budget.limit
                )
            }
            .sorted {
                BudgetMath.progress(spent: $0.spent, limit: $0.limit)
                    > BudgetMath.progress(spent: $1.spent, limit: $1.limit)
            }

        return BudgetEntry(date: .now, monthTotal: monthTotal, items: Array(items.prefix(3)))
    }
}

struct BudgetItemRow: View {
    let item: BudgetEntry.Item

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(item.name)
                    .font(.caption)
                    .bold()
                Spacer()
                Text(item.spent.currencyString)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(BudgetMath.progress(spent: item.spent, limit: item.limit), 1.0))
                .tint(BudgetMath.progress(spent: item.spent, limit: item.limit) >= 1.0
                      ? Color.red
                      : Color(hex: item.colorHex))
        }
    }
}

struct SpendWiseWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BudgetEntry

    var body: some View {
        switch family {
        case .systemMedium:
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("This Month")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(entry.monthTotal.currencyString)
                        .font(.headline)
                }
                ForEach(entry.items) { item in
                    BudgetItemRow(item: item)
                }
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text("This Month")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(entry.monthTotal.currencyString)
                    .font(.title3)
                    .bold()
                    .minimumScaleFactor(0.6)
                if let top = entry.items.first {
                    Spacer(minLength: 0)
                    BudgetItemRow(item: top)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct SpendWiseBudgetWidget: Widget {
    let kind = "SpendWiseBudgetWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BudgetTimelineProvider()) { entry in
            SpendWiseWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Budget Status")
        .description("This month's spending against your budgets.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct SpendWiseWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpendWiseBudgetWidget()
    }
}

#Preview(as: .systemMedium) {
    SpendWiseBudgetWidget()
} timeline: {
    BudgetEntry.placeholder
}
