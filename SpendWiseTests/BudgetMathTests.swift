import Foundation
import Testing
@testable import SpendWise

struct BudgetMathTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    // MARK: spent

    @Test func spentFiltersByYearAndMonth() {
        let entries: [(amount: Decimal, date: Date)] = [
            (10, date(2026, 6, 1)),
            (20, date(2026, 6, 30)),
            (40, date(2026, 5, 31)),
            (80, date(2025, 6, 15)),
        ]
        #expect(BudgetMath.spent(entries, year: 2026, month: 6, calendar: calendar) == 30)
    }

    @Test func spentEmptyIsZero() {
        #expect(BudgetMath.spent([], year: 2026, month: 6, calendar: calendar) == 0)
    }

    @Test func spentIncludesMonthBoundaries() {
        let entries: [(amount: Decimal, date: Date)] = [
            (1, date(2026, 6, 1)),
            (2, date(2026, 6, 30)),
        ]
        #expect(BudgetMath.spent(entries, year: 2026, month: 6, calendar: calendar) == 3)
    }

    // MARK: progress / remaining

    @Test func progressFraction() {
        #expect(abs(BudgetMath.progress(spent: 90, limit: 300) - 0.3) < 0.0001)
    }

    @Test func progressZeroLimitIsZero() {
        #expect(BudgetMath.progress(spent: 50, limit: 0) == 0)
        #expect(BudgetMath.progress(spent: 50, limit: -10) == 0)
    }

    @Test func progressCanExceedOne() {
        #expect(abs(BudgetMath.progress(spent: 150, limit: 100) - 1.5) < 0.0001)
    }

    @Test func remaining() {
        #expect(BudgetMath.remaining(spent: 30, limit: 100) == 70)
        #expect(BudgetMath.remaining(spent: 120, limit: 100) == -20)
    }

    // MARK: crossesThreshold

    @Test func crossesWhenLandingExactlyOnLine() {
        #expect(BudgetMath.crossesThreshold(
            previousSpent: 89.99, newSpent: 90, limit: 100, threshold: 0.9
        ))
    }

    @Test func crossesWhenJumpingFarPastLine() {
        #expect(BudgetMath.crossesThreshold(
            previousSpent: 10, newSpent: 200, limit: 100, threshold: 0.9
        ))
    }

    @Test func noCrossWhenAlreadyPastLine() {
        #expect(!BudgetMath.crossesThreshold(
            previousSpent: 90, newSpent: 95, limit: 100, threshold: 0.9
        ))
    }

    @Test func noCrossWhenStillBelowLine() {
        #expect(!BudgetMath.crossesThreshold(
            previousSpent: 50, newSpent: 89.99, limit: 100, threshold: 0.9
        ))
    }

    @Test func noCrossWithZeroLimitOrThreshold() {
        #expect(!BudgetMath.crossesThreshold(
            previousSpent: 0, newSpent: 100, limit: 0, threshold: 0.9
        ))
        #expect(!BudgetMath.crossesThreshold(
            previousSpent: 0, newSpent: 100, limit: 100, threshold: 0
        ))
    }

    @Test func crossAtFullBudgetThreshold() {
        #expect(BudgetMath.crossesThreshold(
            previousSpent: 99, newSpent: 100, limit: 100, threshold: 1.0
        ))
    }

    @Test func isInMatchesOnlySameMonth() {
        #expect(BudgetMath.isIn(date(2026, 6, 12), year: 2026, month: 6, calendar: calendar))
        #expect(!BudgetMath.isIn(date(2026, 7, 1), year: 2026, month: 6, calendar: calendar))
        #expect(!BudgetMath.isIn(date(2025, 6, 12), year: 2026, month: 6, calendar: calendar))
    }
}
