import SwiftUI
import SwiftData
import WidgetKit

struct CSVImportView: View {
    private let rows: [[String]]

    @Query(sort: \SpendCategory.name) private var existingCategories: [SpendCategory]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var mapping = CSVColumnMapping()
    @State private var hasHeaderRow = true

    init(rows: [[String]]) {
        self.rows = rows
    }

    private var columnCount: Int {
        rows.first?.count ?? 0
    }

    private var headerRow: [String]? {
        hasHeaderRow ? rows.first : nil
    }

    private func columnLabel(for index: Int) -> String {
        if hasHeaderRow, let header = rows.first, index < header.count {
            return header[index]
        }
        return "Column \(index + 1)"
    }

    private var parsedResult: (parsed: [ParsedTransaction], skipped: Int) {
        TransactionCSV.records(rows: rows, mapping: mapping, hasHeaderRow: hasHeaderRow)
    }

    private var previewRecords: [ParsedTransaction] {
        Array(parsedResult.parsed.prefix(3))
    }

    private var canImport: Bool {
        mapping.isUsable && !parsedResult.parsed.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Options") {
                    Toggle("First row is a header", isOn: $hasHeaderRow)
                        .onChange(of: hasHeaderRow) { _, _ in
                            recomputeMapping()
                        }
                }

                Section("Columns") {
                    columnPicker(title: "Date", selection: $mapping.dateColumn)
                    columnPicker(title: "Amount", selection: $mapping.amountColumn)
                    columnPicker(title: "Category", selection: $mapping.categoryColumn)
                    columnPicker(title: "Note", selection: $mapping.noteColumn)
                }

                Section {
                    if previewRecords.isEmpty {
                        Text("No valid rows to preview.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(previewRecords.indices, id: \.self) { index in
                            let record = previewRecords[index]
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.date.formatted(.dateTime.month().day().year()))
                                    .font(.caption.bold())
                                HStack {
                                    Text(record.amount.currencyString)
                                        .font(.caption)
                                    if let category = record.category {
                                        Text("· \(category)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    if !record.note.isEmpty {
                                        Text("· \(record.note)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text("Preview")
                } footer: {
                    let result = parsedResult
                    Text("\(result.parsed.count) rows ready, \(result.skipped) will be skipped.")
                }
            }
            .navigationTitle("Import CSV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        importTransactions()
                    }
                    .disabled(!canImport)
                }
            }
            .onAppear {
                recomputeMapping()
            }
        }
    }

    @ViewBuilder
    private func columnPicker(title: String, selection: Binding<Int?>) -> some View {
        Picker(title, selection: selection) {
            Text("—").tag(Optional<Int>.none)
            ForEach(0..<columnCount, id: \.self) { index in
                Text(columnLabel(for: index)).tag(Optional(index))
            }
        }
    }

    private func recomputeMapping() {
        if hasHeaderRow, let header = rows.first {
            mapping = TransactionCSV.autoMapping(header: header)
        } else {
            mapping = CSVColumnMapping()
        }
    }

    private func importTransactions() {
        let result = parsedResult
        guard !result.parsed.isEmpty else { return }

        // Build a lookup of existing categories by lowercased name
        var categoryLookup: [String: SpendCategory] = Dictionary(
            uniqueKeysWithValues: existingCategories.map { ($0.name.lowercased(), $0) }
        )

        for parsed in result.parsed {
            var resolvedCategory: SpendCategory?

            if let categoryName = parsed.category, !categoryName.isEmpty {
                let key = categoryName.lowercased()
                if let existing = categoryLookup[key] {
                    resolvedCategory = existing
                } else {
                    let newCategory = SpendCategory(name: categoryName)
                    modelContext.insert(newCategory)
                    categoryLookup[key] = newCategory
                    resolvedCategory = newCategory
                }
            }

            let transaction = Transaction(
                amount: parsed.amount,
                date: parsed.date,
                note: parsed.note,
                category: resolvedCategory
            )
            modelContext.insert(transaction)
        }

        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}

#Preview {
    let sampleRows = [
        ["date", "amount", "category", "note"],
        ["2024-01-15", "54.20", "Groceries", "Weekly shop"],
        ["2024-01-16", "18.75", "Dining", "Lunch"],
        ["bad", "row", "", ""],
    ]
    return CSVImportView(rows: sampleRows)
        .modelContainer(SharedStore.makeInMemoryContainer())
}
