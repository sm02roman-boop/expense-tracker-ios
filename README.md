<div align="center">

  <a href="https://github.com/sm02roman-boop/expense-tracker-ios/releases/latest">
    <img src="assets/hero-banner.png" alt="Expense Tracker for iOS" width="100%" />
  </a>

  <br/><br/>

  [![Download IPA](https://img.shields.io/github/v/release/sm02roman-boop/expense-tracker-ios?style=for-the-badge&logo=apple&color=EA3B35&label=Download%20IPA)](https://github.com/sm02roman-boop/expense-tracker-ios/releases/latest)
  [![Live Showcase](https://img.shields.io/badge/GitHub%20Pages-Live%20Showcase-020203?style=for-the-badge&logo=githubpages&logoColor=white)](https://sm02roman-boop.github.io/expense-tracker-ios/)
  [![Build IPA](https://img.shields.io/github/actions/workflow/status/sm02roman-boop/expense-tracker-ios/build-ipa.yml?branch=main&style=for-the-badge&logo=githubactions&label=iOS%20CI%20Build)](https://github.com/sm02roman-boop/expense-tracker-ios/actions/workflows/build-ipa.yml)
  [![License](https://img.shields.io/badge/License-Apache%202.0-orange?style=for-the-badge)](LICENSE)

  <br/>

  ![iOS 17+](https://img.shields.io/badge/iOS-17.0%2B-020203?style=flat-square&logo=apple&logoColor=white)
  ![Swift](https://img.shields.io/badge/Swift-5.9%20%2F%20SwiftUI-F05138?style=flat-square&logo=swift&logoColor=white)
  ![SQLite3](https://img.shields.io/badge/Database-Local%20SQLite3-003B57?style=flat-square&logo=sqlite&logoColor=white)
  ![Biometrics](https://img.shields.io/badge/Security-Face%20ID%20%2F%20Touch%20ID-4CAF50?style=flat-square&logo=apple&logoColor=white)
  ![Offline](https://img.shields.io/badge/Privacy-100%25%20Offline-767677?style=flat-square)

  <br/>

  [**📦 Download `.ipa` (Sideloadly)**](https://github.com/sm02roman-boop/expense-tracker-ios/releases/latest) •
  [**🌐 Live Product Page**](https://sm02roman-boop.github.io/expense-tracker-ios/) •
  [**⚙️ CI Builds**](https://github.com/sm02roman-boop/expense-tracker-ios/actions) •
  [**🚀 TestFlight Workflow**](.github/workflows/testflight.yml) •
  [**📱 Original Repo**](https://github.com/nabil24024004/expense-tracker)

</div>

---

## 📱 Screen Showcase

<div align="center">
  <img src="assets/screens-showcase.png" alt="Expense Tracker iOS Screens Showcase" width="100%" />
</div>

---

## 🧭 App Flow & Architecture

```mermaid
flowchart LR
    A["🚀 Launch App"] --> B{"First Launch?"}
    B -- Yes --> C["✨ Onboarding\nTRACK • MONITOR • FORECAST\n+ Profile & Currency"]
    B -- No --> D{"Face ID / Touch ID\nEnabled?"}
    C --> D
    D -- Yes --> E["🔒 AuthView\nLocalAuthentication"]
    D -- No --> F["📱 Main Workspace"]
    E -- Verified --> F

    subgraph F["MainContainerView + Floating Glass Tab Bar"]
        direction TB
        T1["🏠 Home\nBalance • Wallets • Quick Hub • 7D Chart"]
        T2["📒 Logs\nSearch • Filters • Debts • Planned"]
        T3["📊 Stats\nTrends • Forecast • Liability Analytics"]
        T4["👤 Profile\nBudget • Currency • Export/Import • Privacy"]
    end

    F <--> G[("🗄️ ExpenseTrackerCore\nLocal SQLite3 DB")]
    G --> H["📁 On-Device Exports\n.xlsx • .pdf • .csv • .json"]
```

---

## ⚡ Highlights at a Glance

| Feature | iOS Implementation |
| :--- | :--- |
| 🛡️ **100% Offline & Private** | Zero network calls, zero telemetry, zero accounts. All records live in an on-device `SQLite3` database. |
| 🧮 **Inline Math Calculator** | Enter expressions like `150 + 45 * 1.05` or `2500 / 4 + 120` directly in the amount field with live preview. |
| 💳 **Multi-Wallet Accounts** | Cash, Banks, Mobile Banking (`bKash`, `Nagad`, `Rocket`), Cards (`Visa`, `Mastercard`, `Amex`), Savings, and inter-wallet transfers. |
| 🔄 **Recurring & Auto-Deposit** | Schedule daily, weekly, monthly, or yearly bills & salaries. Incomes auto-credit on due dates; overdue bills show **Pay / Skip**. |
| 🤝 **Debts & Receivables** | Track money owed (`DEBT`) and money owed to you (`DUE`) with due dates and one-tap partial or full settlement into your ledger. |
| 📈 **Forecasting & Analytics** | Smooth interactive 7-day / 4-week Bezier line charts, category breakdown bars, daily pace, and period-end savings forecasts. |
| 🔒 **Face ID & Privacy Shield** | Hardware-backed `LocalAuthentication` app lock + **Hide Balance** (`••••`) & **Hide Income Logs** toggles. |
| 📁 **Cross-Platform Portability** | Pure Swift `.xlsx` multi-sheet export/import, native A4 `.pdf` reports, `.csv`, and full `.json` backup/restore compatible with Android & Desktop. |

---

## 🎨 Visual Design System

| Token | Light Mode | Dark Mode | Usage |
| :--- | :--- | :--- | :--- |
| **Background** | ![#F3F3F1](https://img.shields.io/badge/-%23F3F3F1-F3F3F1?style=flat-square) | ![#0C0C0E](https://img.shields.io/badge/-%230C0C0E-0C0C0E?style=flat-square) | Primary canvas |
| **Card Surface** | ![#E5E5E2](https://img.shields.io/badge/-%23E5E5E2-E5E5E2?style=flat-square) | ![#18181B](https://img.shields.io/badge/-%2318181B-18181B?style=flat-square) | Cards, pills, controls |
| **Dark Feature Card** | ![#020203](https://img.shields.io/badge/-%23020203-020203?style=flat-square) | ![#242428](https://img.shields.io/badge/-%23242428-242428?style=flat-square) | Account cards, 7D chart |
| **Primary Accent** | ![#EA3B35](https://img.shields.io/badge/-%23EA3B35-EA3B35?style=flat-square) | ![#EA3B35](https://img.shields.io/badge/-%23EA3B35-EA3B35?style=flat-square) | FAB, CTAs, expenses, alerts |
| **Income Accent** | ![#4CAF50](https://img.shields.io/badge/-%234CAF50-4CAF50?style=flat-square) | ![#4CAF50](https://img.shields.io/badge/-%234CAF50-4CAF50?style=flat-square) | Income & receivables |

---

## 🗂️ Project Structure

```text
ExpenseTrackerIOS/
├── .github/workflows/
│   ├── build-ipa.yml               # Automated macOS CI: tests + unsigned .ipa + GitHub Releases
│   └── testflight.yml              # Manual App Store Connect / TestFlight archive & upload
├── assets/                         # Hero banner, 4-screen mockup showcase, app icon
├── docs/                           # GitHub Pages live showcase (sm02roman-boop.github.io/expense-tracker-ios)
├── Packages/ExpenseTrackerCore/    # Dependency-free Swift Package (iOS + macOS tested)
│   ├── Sources/ExpenseTrackerCore/
│   │   ├── Models.swift            # Account, Expense, DebtDue, PlannedTransaction, Currency
│   │   ├── LocalDatabase.swift     # Native SQLite3 persistence (Room-compatible schema)
│   │   ├── MathEvaluator.swift     # Recursive-descent inline arithmetic parser
│   │   ├── BudgetPeriodHelper.swift# Monthly / Weekly / Custom cycle projections
│   │   ├── AnalyticsEngine.swift   # 7D, 4W, and category spending aggregation
│   │   ├── ZipArchive.swift        # Pure Swift + Compression framework ZIP engine
│   │   ├── ExcelHelper.swift       # Multi-sheet .xlsx & .csv reader/writer
│   │   ├── JSONBackupHelper.swift  # Full JSON snapshot backup & restore
│   │   └── ExpenseTrackerStore.swift
│   └── Tests/ExpenseTrackerCoreTests/
├── ExpenseTrackerApp/              # Native SwiftUI iOS 17+ Application
│   ├── Theme/                      # Light/Dark palettes & GlassBox
│   ├── Services/                   # BiometricService, NotificationService, PDFExporter
│   ├── Components/                 # FloatingTabBar, SmoothLineChartView, SimpleBarChartView
│   └── Views/                      # Onboarding, Auth, Home, History, Debts, Analytics, Profile, Modals
├── ExpenseTracker.xcodeproj/
└── build_ipa.sh                    # Local unsigned .ipa builder
```

---

## 📲 Installation

### Option A: Sideloadly (Free Apple ID — No Xcode Required)

1. Download **`ExpenseTracker-unsigned.ipa`** from [**Releases**](https://github.com/sm02roman-boop/expense-tracker-ios/releases/latest).
2. Open **Sideloadly** and connect your iPhone / iPad via USB.
3. Drag `ExpenseTracker-unsigned.ipa` into Sideloadly, enter your Apple ID, keep **Use automatic bundle ID** enabled, and click **Start**.
4. On your device: **Settings → General → VPN & Device Management → Trust** your Apple ID profile.

### Option B: Build from Source in Xcode

```bash
git clone https://github.com/sm02roman-boop/expense-tracker-ios.git
cd expense-tracker-ios
open ExpenseTracker.xcodeproj
```

Or build an unsigned `.ipa` locally from Terminal:

```bash
./build_ipa.sh
# Output: build/ExpenseTracker-unsigned.ipa
```

### Option C: TestFlight (Paid Apple Developer Account)

Use the [Upload to TestFlight](.github/workflows/testflight.yml) workflow after adding your App Store Connect API key (`APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_ISSUER_ID`, `APP_STORE_CONNECT_API_PRIVATE_KEY`), `APPLE_TEAM_ID`, and signing secrets (`DISTRIBUTION_CERTIFICATE_BASE64`, `DISTRIBUTION_CERTIFICATE_PASSWORD`, `PROVISIONING_PROFILE_BASE64`, `PROVISIONING_PROFILE_NAME`).

---

## 🧪 Running Core Tests

```bash
cd Packages/ExpenseTrackerCore
swift test
```

---

## 📄 License & Credits

- Licensed under the **Apache License 2.0** — see [LICENSE](LICENSE).
- Original Android & Desktop Expense Tracker created by **Azwad Abrar Nabil** ([NeoSparkX](https://neosparkx.com/) / [`nabil24024004/expense-tracker`](https://github.com/nabil24024004/expense-tracker)).
