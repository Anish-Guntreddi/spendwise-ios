import Foundation
import Testing
@testable import SpendWise

struct CSVTests {

    // MARK: low-level parse / serialize

    @Test func parseSimpleRows() {
        #expect(CSV.parse("a,b,c\nd,e,f") == [["a", "b", "c"], ["d", "e", "f"]])
    }

    @Test func parseQuotedCommaAndEscapedQuote() {
        let text = "\"a,b\",\"say \"\"hi\"\"\",c"
        #expect(CSV.parse(text) == [["a,b", "say \"hi\"", "c"]])
    }

    @Test func parseMultilineQuotedField() {
        let text = "\"line1\nline2\",x"
        #expect(CSV.parse(text) == [["line1\nline2", "x"]])
    }

    @Test func parseCRLFAndTrailingNewline() {
        #expect(CSV.parse("a,b\r\nc,d\n") == [["a", "b"], ["c", "d"]])
    }

    @Test func parseTrailingEmptyField() {
        #expect(CSV.parse("a,") == [["a", ""]])
    }

    @Test func serializeEscapes() {
        let rows = [["a,b", "say \"hi\"", "plain"]]
        #expect(CSV.serialize(rows) == "\"a,b\",\"say \"\"hi\"\"\",plain")
    }

    @Test func serializeParseRoundTrip() {
        let rows = [
            ["date", "amount", "note"],
            ["2026-06-01", "12.50", "comma, in note"],
            ["2026-06-02", "-3.25", "quote \" and\nnewline"],
        ]
        #expect(CSV.parse(CSV.serialize(rows)) == rows)
    }

    // MARK: amount / date parsing

    @Test func parseAmountVariants() {
        #expect(TransactionCSV.parseAmount("$1,234.56") == Decimal(string: "1234.56"))
        #expect(TransactionCSV.parseAmount("(45.00)") == Decimal(string: "-45.00"))
        #expect(TransactionCSV.parseAmount("-12.5") == Decimal(string: "-12.5"))
        #expect(TransactionCSV.parseAmount("12") == Decimal(12))
        #expect(TransactionCSV.parseAmount("not a number") == nil)
        #expect(TransactionCSV.parseAmount("") == nil)
    }

    @Test func parseDateFormats() {
        #expect(TransactionCSV.parseDate("2026-06-12") != nil)
        #expect(TransactionCSV.parseDate("06/12/2026") != nil)
        #expect(TransactionCSV.parseDate("Jun 12, 2026") != nil)
        #expect(TransactionCSV.parseDate("tomorrow") == nil)
        #expect(TransactionCSV.parseDate("") == nil)
    }

    // MARK: mapping

    @Test func autoMappingFromHeader() {
        let mapping = TransactionCSV.autoMapping(
            header: ["Posted Date", "Description", "Category", "Amount"]
        )
        #expect(mapping.dateColumn == 0)
        #expect(mapping.noteColumn == 1)
        #expect(mapping.categoryColumn == 2)
        #expect(mapping.amountColumn == 3)
    }

    @Test func recordsSkipsBadRowsAndBlankLines() {
        let rows = [
            ["date", "amount", "note"],
            ["2026-06-01", "10.00", "ok"],
            ["", "", ""],
            ["garbage", "10.00", "bad date"],
            ["2026-06-02", "abc", "bad amount"],
            ["2026-06-03", "20.00", "ok too"],
        ]
        let mapping = CSVColumnMapping(dateColumn: 0, amountColumn: 1, categoryColumn: nil, noteColumn: 2)
        let result = TransactionCSV.records(rows: rows, mapping: mapping, hasHeaderRow: true)
        #expect(result.parsed.count == 2)
        #expect(result.skipped == 2)
        #expect(result.parsed[0].note == "ok")
        #expect(result.parsed[1].amount == 20)
    }

    @Test func unusableMappingParsesNothing() {
        let rows = [["2026-06-01", "10.00"]]
        let mapping = CSVColumnMapping(dateColumn: nil, amountColumn: 1, categoryColumn: nil, noteColumn: nil)
        let result = TransactionCSV.records(rows: rows, mapping: mapping, hasHeaderRow: false)
        #expect(result.parsed.isEmpty)
        #expect(result.skipped == 1)
    }

    // MARK: full export → import round trip

    @Test func exportImportRoundTrip() {
        let calendar = Calendar(identifier: .gregorian)
        func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
            calendar.date(from: DateComponents(year: y, month: m, day: d))!
        }
        let original = [
            ParsedTransaction(amount: Decimal(string: "54.20")!, date: day(2026, 6, 1), note: "Weekly groceries", category: "Groceries"),
            ParsedTransaction(amount: Decimal(string: "-12.00")!, date: day(2026, 5, 14), note: "Refund, partial", category: nil),
            ParsedTransaction(amount: Decimal(string: "9.99")!, date: day(2026, 4, 30), note: "Quote \" inside", category: "Entertainment"),
        ]

        let csvText = TransactionCSV.export(original)
        let rows = CSV.parse(csvText)
        let mapping = TransactionCSV.autoMapping(header: rows[0])
        let result = TransactionCSV.records(rows: rows, mapping: mapping, hasHeaderRow: true)

        #expect(result.skipped == 0)
        #expect(result.parsed == original)
    }
}
