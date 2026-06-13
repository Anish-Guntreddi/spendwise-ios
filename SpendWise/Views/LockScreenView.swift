import SwiftUI

struct LockScreenView: View {
    @Environment(AppLockController.self) private var appLock

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("SpendWise is locked")
                .font(.title2)
                .bold()
            if let error = appLock.unlockError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Button {
                Task { await appLock.unlock() }
            } label: {
                Label("Unlock", systemImage: "faceid")
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
    }
}

#Preview {
    LockScreenView()
        .environment(AppLockController())
}
