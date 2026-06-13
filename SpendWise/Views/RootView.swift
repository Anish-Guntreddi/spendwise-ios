import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(AppLockController.self) private var appLock
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            ContentView()
            if appLock.isLocked {
                LockScreenView()
                    .transition(.opacity)
            }
        }
        .task {
            SeedData.seedIfNeeded(context: modelContext)
            await BudgetAlerts.requestAuthorizationIfNeeded()
            if appLock.isLocked {
                await appLock.unlock()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                appLock.lockIfEnabled()
            }
        }
    }
}

#Preview {
    RootView()
        .environment(AppLockController())
        .modelContainer(SharedStore.makeInMemoryContainer())
}
