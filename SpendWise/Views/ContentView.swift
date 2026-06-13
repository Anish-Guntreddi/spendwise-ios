import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Transactions", systemImage: "list.bullet.rectangle.fill") {
                TransactionListView()
            }
            Tab("Budgets", systemImage: "chart.bar.doc.horizontal.fill") {
                BudgetListView()
            }
            Tab("Trends", systemImage: "chart.xyaxis.line") {
                TrendsView()
            }
            Tab("Settings", systemImage: "gearshape.fill") {
                SettingsView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(SharedStore.makeInMemoryContainer())
}
