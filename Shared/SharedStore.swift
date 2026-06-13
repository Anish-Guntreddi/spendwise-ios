import Foundation
import SwiftData

/// Single source of truth for the SwiftData stack. The store lives in an App Group
/// container so the widget extension reads the same database as the app.
enum SharedStore {
    static let appGroupID = "group.com.anishguntreddi.spendwise"

    static var schema: Schema {
        Schema([Transaction.self, SpendCategory.self, Budget.self])
    }

    static func makeContainer() -> ModelContainer {
        let schema = schema
        do {
            let config = ModelConfiguration(
                "SpendWise",
                schema: schema,
                groupContainer: .identifier(appGroupID)
            )
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // App Group unavailable (e.g. unusual signing context) — fall back to the
            // default store so the app still works; the widget will show placeholders.
            do {
                let config = ModelConfiguration("SpendWise", schema: schema)
                return try ModelContainer(for: schema, configurations: [config])
            } catch {
                let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                return try! ModelContainer(for: schema, configurations: [config])
            }
        }
    }

    static func makeInMemoryContainer() -> ModelContainer {
        let schema = schema
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: [config])
    }
}
