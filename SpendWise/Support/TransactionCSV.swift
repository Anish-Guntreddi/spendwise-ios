import Foundation

struct ParsedTransaction: Equatable {
    var amount: Decimal
    var date: Date
    var note: String
    var category: String?
}

/// Which CSV column feeds which transaction field. Nil = column not present.
struct CSVColumnMapping: Equatable {
    var dateColumn: Int?
    var amountColumn: Int?
    var categoryColumn: Int?
    var noteColumn: Int?

    var isUsable: Bool { dateColumn != nil && amountColumn != nil }
}

enum TransactionCSV {
    static let exportHeader = ["date", "amount", "category", "note"]

    private static let dateFormats = [
        "yyyy-MM-dd",
        "yyyy-MM-dd'T'HH:mm:ss",
        "MM/dd/yyyy",
        "M/d/yy",
        "MMM d, yyyy",
    ]

    private static let formatters: [DateFormatter] = dateFormats.map { format in
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter
    }

    private static let exportFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func parseDate(_ string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        for formatter in formatters {
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }
        return ISO8601DateFormatter().date(from: trimmed)
    }

    /// Accepts "$1,234.56", "(45.00)" (negative), "-12.5", "12".
    static func parseAmount(_ string: String) -> Decimal? {
        var trimmed = string.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        var negative = false
        if trimmed.hasPrefix("("), trimmed.hasSuffix(")") {
            negative = true
            trimmed = String(trimmed.dropFirst().dropLast())
        }
        trimmed = trimmed.replacingOccurrences(of: "$", with: "")
        trimmed = trimmed.replacingOccurrences(of: ",", with: "")
        trimmed = trimmed.trimmingCharacters(in: .whitespaces)
        guard let value = Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        return negative ? -value : value
    }

    /// Guess a column mapping from a header row.
    static func autoMapping(header: [String]) -> CSVColumnMapping {
        var mapping = CSVColumnMapping()
        for (index, raw) in header.enumerated() {
            let name = raw.lowercased()
            if mapping.dateColumn == nil, name.contains("date") {
                mapping.dateColumn = index
            } else if mapping.amountColumn == nil,
                      name.contains("amount") || name.contains("price") || name.contains("value") || name.contains("cost") {
                mapping.amountColumn = index
            } else if mapping.categoryColumn == nil, name.contains("categ") {
                mapping.categoryColumn = index
            } else if mapping.noteColumn == nil,
                      name.contains("note") || name.contains("desc") || name.contains("memo") {
                mapping.noteColumn = index
            }
        }
        return mapping
    }

    /// Convert raw CSV rows into transactions. Rows that fail to parse are skipped
    /// and reported so the import UI can show what was dropped.
    static func records(
        rows: [[String]],
        mapping: CSVColumnMapping,
        hasHeaderRow: Bool
    ) -> (parsed: [ParsedTransaction], skipped: Int) {
        guard mapping.isUsable else { return ([], rows.count) }
        var parsed: [ParsedTransaction] = []
        var skipped = 0
        let dataRows = hasHeaderRow ? Array(rows.dropFirst()) : rows

        for row in dataRows {
            if row.allSatisfy(\.isEmpty) { continue }

            func value(at column: Int?) -> String? {
                guard let column, column < row.count else { return nil }
                return row[column]
            }

            guard
                let dateString = value(at: mapping.dateColumn),
                let amountString = value(at: mapping.amountColumn),
                let date = parseDate(dateString),
                let amount = parseAmount(amountString)
            else {
                skipped += 1
                continue
            }

            let category = value(at: mapping.categoryColumn)
                .flatMap { $0.isEmpty ? nil : $0 }
            parsed.append(ParsedTransaction(
                amount: amount,
                date: date,
                note: value(at: mapping.noteColumn) ?? "",
                category: category
            ))
        }
        return (parsed, skipped)
    }

    /// Day-granularity export (dates serialize as yyyy-MM-dd).
    static func export(_ records: [ParsedTransaction]) -> String {
        var rows = [exportHeader]
        for record in records {
            rows.append([
                exportFormatter.string(from: record.date),
                "\(record.amount)",
                record.category ?? "",
                record.note,
            ])
        }
        return CSV.serialize(rows)
    }
}
