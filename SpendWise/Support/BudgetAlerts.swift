import Foundation
import UserNotifications

/// Local notifications for budget-threshold crossings.
enum BudgetAlerts {
    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
    }

    static func notifyThresholdCrossed(
        categoryName: String,
        spent: Decimal,
        limit: Decimal,
        threshold: Double
    ) async {
        let content = UNMutableNotificationContent()
        let percent = Int((threshold * 100).rounded())
        content.title = "\(categoryName) budget alert"
        content.body = "You've passed \(percent)% of your \(categoryName) budget: "
            + "\(spent.currencyString) of \(limit.currencyString)."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "budget-\(categoryName)-\(percent)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}
