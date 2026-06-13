import Foundation
import LocalAuthentication
import Observation

/// Face ID / passcode gate. Locks when the app backgrounds (if enabled) and
/// unlocks via LocalAuthentication.
@Observable
final class AppLockController {
    static let enabledKey = "appLockEnabled"

    var isLocked: Bool
    var unlockError: String?
    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            if !isEnabled {
                isLocked = false
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        let enabled = defaults.bool(forKey: Self.enabledKey)
        isEnabled = enabled
        isLocked = enabled
    }

    func lockIfEnabled() {
        if isEnabled {
            isLocked = true
        }
    }

    func unlock() async {
        guard isEnabled else {
            isLocked = false
            return
        }
        let context = LAContext()
        var policyError: NSError?
        // Biometrics with passcode fallback; on a simulator with no enrolled Face ID
        // we surface the reason and let the user through rather than dead-locking them.
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            unlockError = policyError?.localizedDescription
            isLocked = false
            return
        }
        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Unlock SpendWise to view your budgets."
            )
            if success {
                isLocked = false
                unlockError = nil
            }
        } catch {
            unlockError = error.localizedDescription
        }
    }
}
