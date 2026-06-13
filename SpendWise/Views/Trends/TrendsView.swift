import SwiftUI
import SwiftData
import Charts

// MARK: - Chart data helpers

private struct MonthCategoryTotal: Identifiable {
    let id = UUID()
    let monthStart: Date
    let categoryName: String
    let colorHex: String
    let total: Double
}

private struct CategoryTotal: Identifiable {
    let id = UUID()
    let categoryName: String
    let colorHex: String
    let total: Double
}

// MARK: - TrendsView

struct TrendsView: View {
    @Query private var transactions: [Transaction]

    private var calendar: Calendar { .current }

    private var last6MonthStarts: [Date] {
        let now = Date.now
        let comps = calendar.dateComponents([.year, .month], from: now)
        guard let thisMonth = calendar.date(from: comps) else { return [] }
        return (0..<6).compactMap { offset in
            calendar.date(byAdding: .month, value: -offset, to: thisMonth)
        }.reversed()
    }

    private var stackedData: [MonthCategoryTotal] {
        var result: [MonthCategoryTotal] = []
        for monthStart in last6MonthStarts {
            let comps = calendar.dateComponents([.year, .month], from: monthStart)
            guard let year = comps.year, let month = comps.month else { continue }

            let monthTransactions = transactions.filter {
                BudgetMath.isIn($0.date, year: year, month: month, calendar: calendar)
            }

            let grouped = Dictionary(grouping: monthTransactions) {
                $0.category?.name ?? "Uncategorized"
            }

            for (name, txs) in grouped {
                let colorHex = txs.first?.category?.colorHex ?? "#5E81AC"
                let total = txs.reduce(Decimal.zero) { $0 + $1.amount }.doubleValue
                if total > 0 {
                    result.append(MonthCategoryTotal(
                        monthStart: monthStart,
                        categoryName: name,
                        colorHex: colorHex,
                        total: total
                    ))
                }
            }
        }
        return result
    }

    private var thisMonthTotals: [CategoryTotal] {
        let now = Date.now
        let comps = calendar.dateComponents([.year, .month], from: now)
        guard let year = comps.year, let month = comps.month else { return [] }

        let monthTransactions = transactions.filter {
            BudgetMath.isIn($0.date, year: year, month: month, calendar: calendar)
        }

        let grouped = Dictionary(grouping: monthTransactions) {
            $0.category?.name ?? "Uncategorized"
        }

        return grouped.compactMap { name, txs in
            let total = txs.reduce(Decimal.zero) { $0 + $1.amount }.doubleValue
            guard total > 0 else { return nil }
            let colorHex = txs.first?.category?.colorHex ?? "#5E81AC"
            return CategoryTotal(categoryName: name, colorHex: colorHex, total: total)
        }.sorted { $0.total > $1.total }
    }

    private var thisMonthTotal: Decimal {
        let now = Date.now
        let comps = calendar.dateComponents([.year, .month], from: now)
        guard let year = comps.year, let month = comps.month else { return .zero }
        return transactions
            .filter { BudgetMath.isIn($0.date, year: year, month: month, calendar: calendar) }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    // Unique category names and matching Color values for the style scale
    private var allCategoryNames: [String] {
        let names = stackedData.map(\.categoryName)
        var seen = Set<String>()
        return names.filter { seen.insert($0).inserted }
    }

    private var categoryColors: [Color] {
        allCategoryNames.map { name in
            if let item = stackedData.first(where: { $0.categoryName == name }) {
                return Color(hex: item.colorHex)
            }
            return Color.gray
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if transactions.isEmpty {
                    ContentUnavailableView(
                        "No Data Yet",
                        systemImage: "chart.pie",
                        description: Text("Add transactions to see trends.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // MARK: Last 6 Months Bar Chart
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Last 6 Months")
                                    .font(.headline)
                                    .padding(.horizontal)

                                Chart(stackedData) { item in
                                    BarMark(
                                        x: .value("Month", item.monthStart, unit: .month),
                                        y: .value("Amount", item.total)
                                    )
                                    .foregroundStyle(by: .value("Category", item.categoryName))
                                }
                                .chartForegroundStyleScale(
                                    domain: allCategoryNames,
                                    range: categoryColors
                                )
                                .chartXAxis {
                                    AxisMarks(values: .stride(by: .month)) { value in
                                        AxisValueLabel(format: .dateTime.month(.abbreviated))
                                    }
                                }
                                .frame(height: 220)
                                .padding(.horizontal)
                            }

                            Divider()

                            // MARK: This Month Donut Chart
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("This Month")
                                        .font(.headline)
                                    Spacer()
                                    Text(thisMonthTotal.currencyString)
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)

                                if thisMonthTotals.isEmpty {
                                    Text("No spending this month yet.")
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal)
                                } else {
                                    Chart(thisMonthTotals) { item in
                                        SectorMark(
                                            angle: .value("Amount", item.total),
                                            innerRadius: .ratio(0.6)
                                        )
                                        .foregroundStyle(by: .value("Category", item.categoryName))
                                        .cornerRadius(4)
                                    }
                                    .chartForegroundStyleScale(
                                        domain: thisMonthTotals.map(\.categoryName),
                                        range: thisMonthTotals.map { Color(hex: $0.colorHex) }
                                    )
                                    .chartLegend(position: .bottom, alignment: .leading)
                                    .frame(height: 260)
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationTitle("Trends")
        }
    }
}

#Preview {
    let container = SharedStore.makeInMemoryContainer()
    SeedData.seed(context: container.mainContext)
    return TrendsView()
        .modelContainer(container)
}
