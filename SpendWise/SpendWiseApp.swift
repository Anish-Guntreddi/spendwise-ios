import SwiftData
import SwiftUI

@main
struct SpendWiseApp: App {
    private let container = SharedStore.makeContainer()
    @State private var appLock = AppLockController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appLock)
        }
        .modelContainer(container)
    }
}
