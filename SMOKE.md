# SpendWise — Manual Smoke Checklist

Run on iPhone 17 Pro simulator (iOS 26.2). App must be freshly installed for step 1.

## 1. First launch & seed data
- [ ] App launches with no crash, lands on the Transactions tab.
- [ ] Transaction list is populated with ~40 seeded expenses grouped by day.
- [ ] Budgets tab shows 6 seeded category budgets for the current month with progress bars.
- [ ] Trends tab renders the 6-month stacked bar chart and the current-month donut.

## 2. Core flow: add transaction → see chart
- [ ] Tap + on Transactions, add "Test coffee" $4.50 in Dining for today. It appears at the top.
- [ ] Budgets tab: Dining progress bar and "spent" amount increased.
- [ ] Trends tab: current month totals reflect the new transaction.

## 3. Budget threshold alert
- [ ] In Budgets, add/edit a budget so the category is just below its alert threshold
      (e.g. Dining limit $100, alert at 90%, spent ≈ $85).
- [ ] Add a transaction that crosses the line (e.g. $10 Dining).
- [ ] A local notification "Dining budget alert" arrives (grant permission on first run;
      background the app to see the banner).
- [ ] Adding another transaction past the line does NOT fire a duplicate alert.

## 4. Face ID lock
- [ ] Simulator menu: Features → Face ID → Enrolled.
- [ ] Settings tab → enable "Require Face ID".
- [ ] Background the app (Home), reopen: lock screen appears.
- [ ] Features → Face ID → Matching Face unlocks the app.
- [ ] Disable the toggle; backgrounding no longer locks.

## 5. CSV round trip
- [ ] Settings → Export CSV… produces a share sheet with SpendWise-Export.csv.
- [ ] Settings → Import CSV… with a sample bank CSV: column mapping auto-detects
      date/amount; preview shows parsed rows; import adds them (new categories created).
- [ ] Malformed rows are reported as skipped, not imported.

## 6. Widget
- [ ] Home screen → long-press → add widget → SpendWise "Budget Status" appears in the
      gallery (small + medium).
- [ ] Medium widget shows this month's total and top-3 category progress bars.
- [ ] Add a transaction in the app; widget updates after the timeline reload.

## Known limitations (documented, accepted for v1)
- Face ID gate is a UI lock (LocalAuthentication boolean), not keychain-bound encryption;
  on a jailbroken device it could be bypassed via runtime tampering. Acceptable for the
  v1 scope (no server secrets); noted per security scan.
- CSV export is day-granularity (times are not preserved).
