# Expense Tracker for iOS

Native SwiftUI iOS port of [`nabil24024004/expense-tracker`](https://github.com/nabil24024004/expense-tracker) (v3.0.0) — 100% offline-first, private personal finance & expense tracker.

## Architecture

- **`Packages/ExpenseTrackerCore/`**: Local Swift Package (zero external dependencies) containing:
  - `Models.swift` (`Account`, `Expense`, `DebtDue`, `PlannedTransaction`, `PeriodProjection`, `AnalyticsSnapshot`, `CurrencyFormatterHelper`)
  - `LocalDatabase.swift` (native `SQLite3` persistence matching the Android Room schema)
  - `MathEvaluator.swift` (inline arithmetic expression parser supporting `+`, `-`, `*`, `/`, parentheses, unary signs, currency/comma stripping)
  - `BudgetPeriodHelper.swift` (Monthly, Weekly, and Custom cycle range & daily-pace savings projection)
  - `AnalyticsEngine.swift` (7-day trend, 4-week trend, category breakdown, daily average)
  - `ZipArchive.swift` & `ExcelHelper.swift` (pure Swift + Apple `Compression` framework `.xlsx` multi-sheet workbook & `.csv` reader/writer compatible with Android & Desktop exports)
  - `JSONBackupHelper.swift` (full JSON snapshot backup/restore)
  - `ExpenseTrackerStore.swift` (reactive `ObservableObject` store managing canonical Cash account, transfers, partial/full debt settlements, recurring/auto-deposit planned transactions, and 80%/100% budget alerts)
- **`ExpenseTrackerApp/`**: Native SwiftUI iOS 17+ app (`ExpenseTracker.xcodeproj`):
  - **Onboarding & Auth**: 3 animated onboarding slides (`TRACK`, `MONITOR`, `FORECAST`) + profile setup + Face ID / Touch ID / Passcode lock (`LocalAuthentication`)
  - **Dashboard (`HomeTabView`)**: Net balance card, Remaining Targeted Budget, Accounts horizontal carousel, Quick Spend Hub, interactive 7-day `SmoothLineChartView`, Debts & Receivables overview, Planned Expenses, Recent Transactions
  - **Ledger & Logs (`HistoryTabView` & `DebtsSectionView`)**: Search, `#tag` lookup, collapsible multi-criteria filters & Weekly/Monthly/Yearly grouping, Debts & Receivables full/partial settlement, Recurring & Scheduled transactions
  - **Analytics (`AnalyticsTabView`)**: Spending Analytics (Overview KPIs, Category Breakdown, Week/Month trend chart, Budget Period Spending Forecast, Spending Insights) & Liability Analytics
  - **Profile & Portability (`ProfileTabView`)**: Avatar picker (`PhotosPicker`), Budget & Cycle customization, Currency switcher, `.xlsx` / `.pdf` / `.csv` / `.json` export & import, Privacy Masking (`Hide Balance`, `Hide Income Logs`), Light/Dark theme switcher

## Running in Xcode

1. Open `ExpenseTrackerIOS/ExpenseTracker.xcodeproj` in **Xcode 15+** (macOS with iOS SDK installed).
2. Select an **iPhone / iPad Simulator** (iOS 17.0+) or a connected physical device.
3. Press **Run (⌘R)**.

## Running Core Unit Tests (No Xcode Required)

```bash
cd ExpenseTrackerIOS/Packages/ExpenseTrackerCore
swift test
```
