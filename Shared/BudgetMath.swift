import Foundation

/// Pure budget arithmetic, kept UI-free so it can be exhaustively unit-tested.
enum BudgetMath {

    static func isIn(_ date: Date, year: Int, month: Int, calendar: Calendar = .current) -> Bool {
        let components = calendar.dateComponents([.year, .month], from: date)
        return components.year == year && components.month == month
    }

    /// Sum of the amounts whose dates fall in the given month.
    static func spent(
        _ entries: [(amount: Decimal, date: Date)],
        year: Int,
        month: Int,
        calendar: Calendar = .current
    ) -> Decimal {
        entries
            .filter { isIn($0.date, year: year, month: month, calendar: calendar) }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    /// Fraction of the budget consumed. 0 when the limit is not positive.
    /// Not clamped — callers clamp for progress bars but may want the raw overage.
    static func progress(spent: Decimal, limit: Decimal) -> Double {
        guard limit > 0 else { return 0 }
        return (spent as NSDecimalNumber).doubleValue / (limit as NSDecimalNumber).doubleValue
    }

    static func remaining(spent: Decimal, limit: Decimal) -> Decimal {
        limit - spent
    }

    /// True exactly when the spend crosses `threshold × limit` going from previous → new.
    /// Returns false when already past the line, so an alert fires once per crossing.
    static func crossesThreshold(
        previousSpent: Decimal,
        newSpent: Decimal,
        limit: Decimal,
        threshold: Double
    ) -> Bool {
        guard limit > 0, threshold > 0 else { return false }
        let line = (limit as NSDecimalNumber)
            .multiplying(by: NSDecimalNumber(value: threshold)) as Decimal
        return previousSpent < line && newSpent >= line
    }
}
