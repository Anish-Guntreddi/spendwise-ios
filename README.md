# SpendWise iOS

![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white) ![iOS 18+](https://img.shields.io/badge/iOS-18%2B-000000?logo=apple&logoColor=white) ![Xcode 26](https://img.shields.io/badge/Xcode-26-1575F9?logo=xcode&logoColor=white) ![Tests](https://img.shields.io/badge/tests-27%20passing-3FB950) ![SwiftUI](https://img.shields.io/badge/SwiftUI-blue)

Native budgeting and spending analytics app. Track expenses, set monthly budgets per
category, see spending trends — fully offline, no account.

## Screenshots

| Transactions | Budgets | Trends | Settings |
|---|---|---|---|
| <img src="screenshots/01-transactions.png" width="200" alt="Transactions"> | <img src="screenshots/02-budgets.png" width="200" alt="Budgets"> | <img src="screenshots/03-trends.png" width="200" alt="Trends"> | <img src="screenshots/04-settings.png" width="200" alt="Settings"> |

## Features
- Transactions with amount, category, date, note; search; day-grouped list
- Monthly budgets per category with progress and remaining/over indicators
- Swift Charts trends: 6-month stacked bars by category + current-month donut
- Local notification when a category crosses its budget alert threshold (once per crossing)
- Face ID app lock (LocalAuthentication, with passcode fallback)
- CSV import with interactive column mapping + CSV export (round-trip tested)
- Home-screen widget (small + medium) showing this month's budget status via a shared
  App Group SwiftData store

## Stack
Swift 6 (default MainActor isolation) · SwiftUI · SwiftData · Swift Charts ·
WidgetKit · LocalAuthentication · UserNotifications. iOS 18.0+, no third-party deps.

## Architecture
- `Shared/` — SwiftData models (`Transaction`, `SpendCategory`, `Budget`), `SharedStore`
  (App Group ModelContainer used by app + widget), pure `BudgetMath`
- `SpendWise/Support/` — CSV codec + transaction CSV mapping, seed data, app lock,
  notification coordinator
- `SpendWise/Views/` — SwiftUI screens (MVVM-light: logic lives in tested modules)
- `SpendWiseWidget/` — WidgetKit extension reading the same store
- `SpendWiseTests/` — Swift Testing suite for budget math, threshold logic, CSV round-trip

## Build & run
```sh
brew install xcodegen   # once
cd SpendWise
xcodegen generate
xcodebuild -project SpendWise.xcodeproj -scheme SpendWise \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
open SpendWise.xcodeproj   # run the SpendWise scheme in the simulator
```
First launch seeds ~40 sample transactions, 6 categories, and current-month budgets.

## Verification
- `xcodebuild … test` — unit tests for budget math, threshold crossing, CSV parse/serialize
- `SMOKE.md` — manual checklist (core flow, alert, Face ID, CSV round trip, widget)

## Known limitations
- Face ID is an app-access gate, not keychain-bound encryption (see SMOKE.md).
- Single currency; no bank sync, cloud sync, or receipt OCR (out of v1 scope).
