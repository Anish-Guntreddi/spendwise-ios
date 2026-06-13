import Foundation
import SwiftData

@Model
final class SpendCategory {
    @Attribute(.unique) var name: String
    var symbolName: String
    var colorHex: String

    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    var transactions: [Transaction] = []

    @Relationship(deleteRule: .cascade, inverse: \Budget.category)
    var budgets: [Budget] = []

    init(name: String, symbolName: String = "tag.fill", colorHex: String = "#5E81AC") {
        self.name = name
        self.symbolName = symbolName
        self.colorHex = colorHex
    }
}

@Model
final class Transaction {
    var amount: Decimal
    var date: Date
    var note: String
    var category: SpendCategory?

    init(amount: Decimal, date: Date = .now, note: String = "", category: SpendCategory? = nil) {
        self.amount = amount
        self.date = date
        self.note = note
        self.category = category
    }
}

@Model
final class Budget {
    var year: Int
    /// 1...12
    var month: Int
    var limit: Decimal
    /// Fraction of the limit (0...1) at which a local notification fires.
    var alertThreshold: Double
    var category: SpendCategory?

    init(year: Int, month: Int, limit: Decimal, alertThreshold: Double = 0.9, category: SpendCategory? = nil) {
        self.year = year
        self.month = month
        self.limit = limit
        self.alertThreshold = alertThreshold
        self.category = category
    }
}
