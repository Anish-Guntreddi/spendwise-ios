import Foundation
import SwiftData

/// Seeds the store on first launch so a reviewer sees a populated app immediately.
enum SeedData {
    static let seededKey = "didSeedSampleData"

    @discardableResult
    static func seedIfNeeded(context: ModelContext, defaults: UserDefaults = .standard) -> Bool {
        guard !defaults.bool(forKey: seededKey) else { return false }
        let existing = (try? context.fetchCount(FetchDescriptor<Transaction>())) ?? 0
        guard existing == 0 else {
            defaults.set(true, forKey: seededKey)
            return false
        }
        seed(context: context)
        defaults.set(true, forKey: seededKey)
        return true
    }

    static func seed(context: ModelContext) {
        let calendar = Calendar.current
        let now = Date.now

        let groceries = SpendCategory(name: "Groceries", symbolName: "cart.fill", colorHex: "#A3BE8C")
        let dining = SpendCategory(name: "Dining", symbolName: "fork.knife", colorHex: "#D08770")
        let transport = SpendCategory(name: "Transport", symbolName: "car.fill", colorHex: "#5E81AC")
        let entertainment = SpendCategory(name: "Entertainment", symbolName: "popcorn.fill", colorHex: "#B48EAD")
        let utilities = SpendCategory(name: "Utilities", symbolName: "bolt.fill", colorHex: "#EBCB8B")
        let shopping = SpendCategory(name: "Shopping", symbolName: "bag.fill", colorHex: "#BF616A")
        let categories = [groceries, dining, transport, entertainment, utilities, shopping]
        for category in categories {
            context.insert(category)
        }

        let components = calendar.dateComponents([.year, .month], from: now)
        if let year = components.year, let month = components.month {
            let limits: [(SpendCategory, Decimal)] = [
                (groceries, 450), (dining, 200), (transport, 150),
                (entertainment, 100), (utilities, 180), (shopping, 150),
            ]
            for (category, limit) in limits {
                context.insert(Budget(year: year, month: month, limit: limit, category: category))
            }
        }

        // (days ago, amount, category, note) — spread over ~3 months for the trends chart.
        let samples: [(Int, Double, SpendCategory, String)] = [
            (0, 54.20, groceries, "Weekly groceries"),
            (1, 18.75, dining, "Lunch with Sam"),
            (2, 32.00, transport, "Gas"),
            (3, 12.99, entertainment, "Movie rental"),
            (4, 86.40, groceries, "Costco run"),
            (5, 45.00, shopping, "Running shoes deposit"),
            (6, 9.50, dining, "Coffee + bagel"),
            (8, 120.00, utilities, "Electric bill"),
            (9, 27.30, dining, "Thai takeout"),
            (11, 48.90, groceries, "Weekly groceries"),
            (12, 15.00, transport, "Parking downtown"),
            (14, 62.75, shopping, "Birthday gift"),
            (16, 22.40, dining, "Brunch"),
            (18, 51.10, groceries, "Weekly groceries"),
            (20, 35.00, entertainment, "Concert ticket fee"),
            (22, 40.00, transport, "Gas"),
            (24, 58.60, groceries, "Weekly groceries"),
            (26, 75.00, utilities, "Internet bill"),
            (28, 19.99, entertainment, "Streaming annual"),
            (31, 49.45, groceries, "Weekly groceries"),
            (33, 24.80, dining, "Pizza night"),
            (35, 38.00, transport, "Gas"),
            (38, 95.20, shopping, "Jacket"),
            (40, 47.60, groceries, "Weekly groceries"),
            (43, 16.25, dining, "Sandwiches"),
            (45, 118.00, utilities, "Electric bill"),
            (48, 52.30, groceries, "Weekly groceries"),
            (50, 28.00, entertainment, "Mini golf"),
            (53, 41.00, transport, "Gas"),
            (55, 63.90, groceries, "Weekly groceries"),
            (58, 33.45, dining, "Date night apps"),
            (61, 21.00, transport, "Rideshare"),
            (63, 56.80, groceries, "Weekly groceries"),
            (66, 80.00, utilities, "Water + trash"),
            (68, 44.99, shopping, "Desk lamp"),
            (71, 50.25, groceries, "Weekly groceries"),
            (74, 26.70, dining, "Ramen"),
            (77, 39.00, transport, "Gas"),
            (80, 14.50, entertainment, "Arcade"),
            (83, 59.95, groceries, "Weekly groceries"),
        ]
        for (daysAgo, amount, category, note) in samples {
            guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: now) else { continue }
            context.insert(Transaction(
                amount: Decimal(amount),
                date: date,
                note: note,
                category: category
            ))
        }
        try? context.save()
    }
}
