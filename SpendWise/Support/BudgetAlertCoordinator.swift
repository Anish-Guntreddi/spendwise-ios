import Foundation
import SwiftData
import WidgetKit

/// Glue between transaction edits and platform features: fires a threshold
/// notification when a save crosses a budget's alert line, and refreshes widgets.
enum BudgetAlertCoordinator {
    /// Call after a transaction is inserted or updated (and saved).
    /// `previousAmount` is the pre-edit amount, nil for a brand-new transaction.
    static func transactionChanged(
        _ transaction: Transaction,
        previousAmount: Decimal?,
        context: ModelContext
    ) async {
        defer { WidgetCenter.shared.reloadAllTimelines() }

        guard let category = transaction.category else { return }
        let components = Calendar.current.dateComponents([.year, .month], from: transaction.date)
        guard let year = components.year, let month = components.month else { return }
        guard
            let budget = category.budgets.first(where: { $0.year == year && $0.month == month }),
            budget.limit > 0
        else { return }

        let entries = category.transactions.map { (amount: $0.amount, date: $0.date) }
        let newSpent = BudgetMath.spent(entries, year: year, month: month)
        let delta = transaction.amount - (previousAmount ?? 0)
        let previousSpent = newSpent - delta

        if BudgetMath.crossesThreshold(
            previousSpent: previousSpent,
            newSpent: newSpent,
            limit: budget.limit,
            threshold: budget.alertThreshold
        ) {
            await BudgetAlerts.notifyThresholdCrossed(
                categoryName: category.name,
                spent: newSpent,
                limit: budget.limit,
                threshold: budget.alertThreshold
            )
        }
    }
}
