import SwiftUI
import ExpenseTrackerCore
#if canImport(UIKit)
import UIKit
#endif

public struct HomeTabView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore

    public let onAddExpense: (String) -> Void
    public let onNavigateTab: (MainAppTab, String?) -> Void
    public let onShowNotifications: () -> Void
    public let onEditBudget: () -> Void
    public let onAddAccount: () -> Void
    public let onAccountClick: (Account) -> Void
    public let onTransferClick: () -> Void
    public let onViewAllAccounts: () -> Void
    public let onAddPlanned: () -> Void
    public let onPlannedClick: (PlannedTransaction) -> Void

    @State private var selectedFilter = "All"
    @State private var expenseToDelete: Expense?
    @State private var pulseAnimate = false

    private static let shortDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "dd MMM"
        return df
    }()

    private static let monthYearFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "MMM yyyy"
        return df
    }()

    private static let fullDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "dd MMM, yyyy"
        return df
    }()

    public init(
        store: ExpenseTrackerStore,
        onAddExpense: @escaping (String) -> Void,
        onNavigateTab: @escaping (MainAppTab, String?) -> Void,
        onShowNotifications: @escaping () -> Void,
        onEditBudget: @escaping () -> Void,
        onAddAccount: @escaping () -> Void,
        onAccountClick: @escaping (Account) -> Void,
        onTransferClick: @escaping () -> Void,
        onViewAllAccounts: @escaping () -> Void,
        onAddPlanned: @escaping () -> Void,
        onPlannedClick: @escaping (PlannedTransaction) -> Void
    ) {
        self.store = store
        self.onAddExpense = onAddExpense
        self.onNavigateTab = onNavigateTab
        self.onShowNotifications = onShowNotifications
        self.onEditBudget = onEditBudget
        self.onAddAccount = onAddAccount
        self.onAccountClick = onAccountClick
        self.onTransferClick = onTransferClick
        self.onViewAllAccounts = onViewAllAccounts
        self.onAddPlanned = onAddPlanned
        self.onPlannedClick = onPlannedClick
    }

    private var displayExpenses: [Expense] {
        let cal = Calendar.current
        let now = Date()
        let todayStart = DateMillisHelper.millis(fromDate: cal.startOfDay(for: now))

        var weekCal = cal
        weekCal.firstWeekday = 1
        let weekday = weekCal.component(.weekday, from: now)
        let weekStartDate = weekCal.date(byAdding: .day, value: -(weekday - 1), to: weekCal.startOfDay(for: now)) ?? now
        let weekStart = DateMillisHelper.millis(fromDate: weekStartDate)

        let monthComps = cal.dateComponents([.year, .month], from: now)
        let monthStartDate = cal.date(from: monthComps) ?? cal.startOfDay(for: now)
        let monthStart = DateMillisHelper.millis(fromDate: monthStartDate)

        let base = store.hideIncome ? store.expenses.filter { $0.type != "INCOME" } : store.expenses
        let filtered: [Expense]
        switch selectedFilter {
        case "Today":
            filtered = base.filter { $0.date >= todayStart }
        case "This Week":
            filtered = base.filter { $0.date >= weekStart }
        case "This Month":
            filtered = base.filter { $0.date >= monthStart }
        default:
            filtered = base
        }
        return Array(filtered.prefix(4))
    }

    private var periodRangeLabel: String {
        switch store.budgetPeriodType {
        case "weekly":
            let r = BudgetPeriodHelper.getPeriodRange(periodType: "weekly", customStart: 0, customEnd: 0)
            return "\(Self.shortDateFormatter.string(from: DateMillisHelper.date(fromMillis: r.start))) - \(Self.shortDateFormatter.string(from: DateMillisHelper.date(fromMillis: r.end)))"
        case "custom":
            if store.budgetCustomStartDate > 0 && store.budgetCustomEndDate > 0 {
                return "\(Self.shortDateFormatter.string(from: DateMillisHelper.date(fromMillis: store.budgetCustomStartDate))) - \(Self.shortDateFormatter.string(from: DateMillisHelper.date(fromMillis: store.budgetCustomEndDate)))"
            }
            return "Select Dates"
        default:
            return Self.monthYearFormatter.string(from: Date())
        }
    }

    private var periodSubLabel: String {
        switch store.budgetPeriodType {
        case "weekly": return "weekly"
        case "custom":
            if store.budgetCustomStartDate > 0 && store.budgetCustomEndDate > 0 {
                return "target period (\(Self.fullDateFormatter.string(from: DateMillisHelper.date(fromMillis: store.budgetCustomStartDate))) - \(Self.fullDateFormatter.string(from: DateMillisHelper.date(fromMillis: store.budgetCustomEndDate))))"
            }
            return "custom"
        default: return "monthly"
        }
    }

    private var hubCategories: [String] {
        var seen = Set<String>()
        var result: [String] = []
        let all = ["Food", "Other"] + store.expenses.map(\.category) + store.plannedTransactions.map(\.category)
        for cat in all where !cat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if seen.insert(cat).inserted {
                result.append(cat)
            }
        }
        return result
    }

    public var body: some View {
        let currency = store.currencySymbol
        let pendingDebts = store.debtsDues.filter { !$0.isCleared && $0.type == "DEBT" }.reduce(0.0) { $0 + $1.amount }
        let pendingDues = store.debtsDues.filter { !$0.isCleared && $0.type == "DUE" }.reduce(0.0) { $0 + $1.amount }
        let remainingBudget = max(0.0, store.budgetLimit - store.activePeriodSpent)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 1. Header Row
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WELCOME BACK")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.5)
                            .foregroundColor(palette.textSecondary)
                        Text(store.userName)
                            .font(.system(size: 22, weight: .black))
                            .tracking(-0.5)
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Button(action: onEditBudget) {
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            Text(periodRangeLabel)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                                .lineLimit(1)
                            Image(systemName: "pencil")
                                .font(.system(size: 10))
                                .foregroundColor(palette.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(palette.cardSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        onNavigateTab(.profile, nil)
                    } label: {
                        profileAvatarCircle
                    }
                    .buttonStyle(.plain)

                    Button(action: onShowNotifications) {
                        ZStack(alignment: .topTrailing) {
                            Circle()
                                .fill(palette.cardSurface)
                                .frame(width: 38, height: 38)
                                .overlay(
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(store.hasUnreadNotifications ? AppThemePalette.primaryAccent : palette.textPrimary)
                                )
                            if store.hasUnreadNotifications {
                                Circle()
                                    .fill(AppThemePalette.primaryAccent)
                                    .frame(width: 9, height: 9)
                                    .overlay(Circle().stroke(palette.background, lineWidth: 1.5))
                                    .scaleEffect(pulseAnimate ? 1.25 : 1.0)
                                    .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: pulseAnimate)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                // 2. Balance & Remaining Budget Summary
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(palette.background)
                            .frame(width: 48, height: 48)
                            .overlay(
                                Image(systemName: "wallet.pass.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(palette.textPrimary)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TOTAL ACCOUNTS BALANCE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundColor(palette.textSecondary)
                            Text(store.hideBalance ? "\(currency)••••" : CurrencyFormatterHelper.format(store.totalAccountsBalance, currency: currency))
                                .font(.system(size: 28, weight: .black))
                                .tracking(-0.8)
                                .foregroundColor(palette.textPrimary)
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    HStack(spacing: 14) {
                        Circle()
                            .fill(palette.cardSurface)
                            .frame(width: 46, height: 46)
                            .overlay(
                                Image(systemName: "chart.pie.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(palette.textSecondary)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text("REMAINING TARGETED BUDGET")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundColor(palette.textSecondary)
                            Text(store.hideBalance ? "\(currency)••••" : CurrencyFormatterHelper.format(remainingBudget, currency: currency))
                                .font(.system(size: 21, weight: .black))
                                .foregroundColor(palette.textPrimary)
                        }
                    }
                    .padding(.horizontal, 4)

                    // Dashed divider
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 1)
                        .overlay(
                            GeometryReader { g in
                                Path { path in
                                    path.move(to: .zero)
                                    path.addLine(to: CGPoint(x: g.size.width, y: 0))
                                }
                                .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                                .foregroundColor(palette.textSecondary.opacity(0.35))
                            }
                        )

                    HStack(spacing: 8) {
                        Circle()
                            .fill(palette.textSecondary.opacity(0.6))
                            .frame(width: 8, height: 8)
                        let spentTxt = store.hideBalance ? "\(currency)••••" : CurrencyFormatterHelper.format(store.activePeriodSpent, currency: currency)
                        Text("\(spentTxt) ")
                            .fontWeight(.bold)
                            .foregroundColor(palette.textPrimary)
                        + Text("spent of \(periodSubLabel) target")
                            .foregroundColor(palette.textSecondary)
                    }
                    .font(.system(size: 13))
                    .padding(.horizontal, 4)
                }

                // 3. Accounts Carousel Card
                accountsSectionCard

                // 4. Quick Spend Hub
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 15))
                            .foregroundColor(AppThemePalette.primaryAccent)
                        Text("QUICK SPEND HUB")
                            .font(.system(size: 13, weight: .black))
                            .tracking(1)
                            .foregroundColor(palette.textPrimary)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(hubCategories, id: \.self) { cat in
                                let style = CategoryStyleHelper.style(for: cat, palette: palette)
                                Button {
                                    onAddExpense(cat)
                                } label: {
                                    VStack(spacing: 10) {
                                        Circle()
                                            .fill(palette.background)
                                            .frame(width: 46, height: 46)
                                            .overlay(
                                                Image(systemName: style.systemImage)
                                                    .font(.system(size: 18, weight: .semibold))
                                                    .foregroundColor(style.tint)
                                            )
                                        Text(cat)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(palette.textPrimary)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 92)
                                    .padding(.vertical, 14)
                                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // 5. Recent Activity 7D Chart Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Recent Activity")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(palette.darkCardTextPrimary)
                            Text("Last 7 days spend trend")
                                .font(.system(size: 11))
                                .foregroundColor(palette.darkCardTextSecondary)
                        }
                        Spacer()
                        Text("7D")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(hex: "#2E2E33"), in: RoundedRectangle(cornerRadius: 10))
                    }

                    SmoothLineChartView(
                        data: store.analyticsSnapshot.last7DaysData,
                        lineColor: .white,
                        gridColor: Color.white.opacity(0.1),
                        dotColor: AppThemePalette.primaryAccent,
                        currency: currency
                    )
                }
                .padding(20)
                .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                // 6. UPDATE Banner Card
                HStack(spacing: 10) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(AppThemePalette.primaryAccent)
                            .frame(width: 6, height: 6)
                        Text("UPDATE")
                            .font(.system(size: 9, weight: .black))
                            .tracking(0.5)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 16))

                    Text(latestUpdateText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                        .lineLimit(1)

                    Spacer()

                    Button {
                        onNavigateTab(.history, nil)
                    } label: {
                        Circle()
                            .fill(palette.background)
                            .frame(width: 34, height: 34)
                            .overlay(
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(8)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // 7. Debts & Receivables Overview Card
                if pendingDebts > 0 || pendingDues > 0 {
                    Button {
                        onNavigateTab(.history, "debts")
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "person.2.fill")
                                    .font(.system(size: 15))
                                    .foregroundColor(AppThemePalette.primaryAccent)
                                Text("DEBTS & RECEIVABLES OVERVIEW")
                                    .font(.system(size: 12, weight: .black))
                                    .tracking(1)
                                    .foregroundColor(palette.textPrimary)
                            }
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("You Owe")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(palette.textSecondary)
                                    Text(CurrencyFormatterHelper.format(pendingDebts, currency: currency, decimals: 0))
                                        .font(.system(size: 18, weight: .black))
                                        .foregroundColor(pendingDebts > 0 ? AppThemePalette.expenseRed : palette.textPrimary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Rectangle()
                                    .fill(palette.background)
                                    .frame(width: 1, height: 34)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text("You Are Owed")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(palette.textSecondary)
                                    Text(CurrencyFormatterHelper.format(pendingDues, currency: currency, decimals: 0))
                                        .font(.system(size: 18, weight: .black))
                                        .foregroundColor(pendingDues > 0 ? AppThemePalette.incomeGreen : palette.textPrimary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, 14)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                            }
                        }
                        .padding(18)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                // 8. Planned Expenses Section
                plannedPaymentsCard

                // 9. Recent Transactions Header + List
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Recent Transactions")
                            .font(.system(size: 20, weight: .black))
                            .tracking(-0.5)
                            .foregroundColor(palette.textPrimary)
                        Spacer()
                        Menu {
                            ForEach(["All", "Today", "This Week", "This Month"], id: \.self) { opt in
                                Button(opt) { selectedFilter = opt }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(selectedFilter)
                                    .font(.system(size: 12, weight: .bold))
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    if displayExpenses.isEmpty {
                        Text(store.expenses.isEmpty
                             ? "No transactions added yet. Tap the + button below to start tracking!"
                             : "No transactions match the selected filter.")
                            .font(.system(size: 14))
                            .foregroundColor(palette.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(24)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    } else {
                        VStack(spacing: 8) {
                            ForEach(displayExpenses) { exp in
                                ExpenseItemRow(
                                    expense: exp,
                                    accounts: store.accounts,
                                    currency: currency,
                                    onDelete: { expenseToDelete = exp }
                                )
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 108)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear { pulseAnimate = true }
        .alert("Delete Transaction", isPresented: Binding(
            get: { expenseToDelete != nil },
            set: { if !$0 { expenseToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { expenseToDelete = nil }
            Button("Delete", role: .destructive) {
                if let exp = expenseToDelete {
                    store.deleteExpense(id: exp.id)
                }
                expenseToDelete = nil
            }
        } message: {
            Text("Are you sure you want to delete '\(expenseToDelete?.description ?? "")'?")
        }
    }

    private var latestUpdateText: String {
        if let last = store.expenses.first(where: { $0.type == "EXPENSE" }) {
            return "Latest: \(CurrencyFormatterHelper.format(last.amount, currency: store.currencySymbol, decimals: 0)) spent on \(last.category)"
        }
        return "Goal target: \(CurrencyFormatterHelper.format(store.budgetLimit, currency: store.currencySymbol, decimals: 0)) set"
    }

    @ViewBuilder
    private var profileAvatarCircle: some View {
        #if canImport(UIKit)
        if let path = store.profileImagePath, let img = UIImage(contentsOfFile: path) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 38, height: 38)
                .clipShape(Circle())
        } else {
            Circle()
                .fill(palette.cardSurface)
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16))
                        .foregroundColor(palette.textPrimary)
                )
        }
        #else
        Circle()
            .fill(palette.cardSurface)
            .frame(width: 38, height: 38)
            .overlay(
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16))
                    .foregroundColor(palette.textPrimary)
            )
        #endif
    }

    private var accountsSectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your Accounts")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    Text("Add or customize your bank, cash or other wallets")
                        .font(.system(size: 12))
                        .foregroundColor(palette.textSecondary)
                }
                Spacer(minLength: 8)
                HStack(spacing: 8) {
                    accountHeaderBtn(icon: "arrow.left.arrow.right", action: onTransferClick)
                    accountHeaderBtn(icon: "list.bullet", action: onViewAllAccounts)
                    accountHeaderBtn(icon: "plus", action: onAddAccount)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(store.accounts) { account in
                        let cardColor = Color(hex: account.colorHex)
                        let sub = AccountIconHelper.subtypeDisplayLabel(for: account.icon)
                        Button {
                            onAccountClick(account)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Circle()
                                        .fill(cardColor.opacity(0.2))
                                        .frame(width: 28, height: 28)
                                        .overlay(
                                            Image(systemName: AccountIconHelper.systemImage(for: account.icon))
                                                .font(.system(size: 13))
                                                .foregroundColor(cardColor)
                                        )
                                    Spacer()
                                    if !account.includeInBalance {
                                        Image(systemName: "eye.slash")
                                            .font(.system(size: 12))
                                            .foregroundColor(palette.textSecondary)
                                    }
                                }
                                Text(account.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(palette.darkCardTextPrimary)
                                    .lineLimit(1)
                                if !sub.isEmpty {
                                    Text(sub)
                                        .font(.system(size: 9))
                                        .foregroundColor(palette.darkCardTextSecondary.opacity(0.7))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Divider().background(palette.darkCardTextSecondary.opacity(0.2))
                                Text(store.hideBalance ? "••••" : CurrencyFormatterHelper.format(account.balance, currency: account.currency.isEmpty ? store.currencySymbol : account.currency, decimals: 0))
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(cardColor)
                            }
                            .padding(12)
                            .frame(width: 150, height: 118, alignment: .leading)
                            .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onAddAccount) {
                        VStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            Text("Add Account")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                        }
                        .frame(width: 140, height: 118)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(palette.textSecondary.opacity(0.25), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func accountHeaderBtn(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(AppThemePalette.primaryAccent.opacity(0.12))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(AppThemePalette.primaryAccent)
                )
        }
        .buttonStyle(.plain)
    }

    private var plannedPaymentsCard: some View {
        let activePlanned = store.plannedTransactions.filter(\.isActive)
        let nowMs = DateMillisHelper.nowMillis()

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "repeat.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(AppThemePalette.primaryAccent)
                    Text("Planned Expenses")
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(palette.textPrimary)
                }
                Spacer()
                Button(action: onAddPlanned) {
                    Circle()
                        .fill(AppThemePalette.primaryAccent.opacity(0.12))
                        .frame(width: 32, height: 32)
                        .overlay(
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(AppThemePalette.primaryAccent)
                        )
                }
                .buttonStyle(.plain)
            }

            if activePlanned.isEmpty {
                Text("No upcoming expenses scheduled.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            } else {
                VStack(spacing: 10) {
                    ForEach(activePlanned.prefix(3)) { planned in
                        let isOverdue = planned.nextDueDate < nowMs
                        let accName = store.accounts.first(where: { $0.id == planned.accountId })?.name ?? "Cash"
                        PlannedTransactionRowCard(
                            planned: planned,
                            accountName: accName,
                            currency: store.currencySymbol,
                            isOverdue: isOverdue,
                            onPay: { store.executePlannedTransaction(planned) },
                            onSkip: { store.skipPlannedTransaction(planned) },
                            onTap: { onPlannedClick(planned) }
                        )
                    }
                }
            }
        }
        .padding(16)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

public struct PlannedTransactionRowCard: View {
    @Environment(\.appPalette) private var palette
    public let planned: PlannedTransaction
    public let accountName: String
    public let currency: String
    public let isOverdue: Bool
    public let onPay: () -> Void
    public let onSkip: () -> Void
    public let onTap: () -> Void

    private static let dateFmt: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "dd MMM, yyyy"
        return df
    }()

    private var ruleString: String {
        if planned.oneTime { return "One-time" }
        let unit: String
        switch planned.intervalType {
        case "DAY": unit = "day"
        case "WEEK": unit = "week"
        case "YEAR": unit = "year"
        default: unit = "month"
        }
        return planned.intervalN == 1 ? "Every \(unit)" : "Every \(planned.intervalN) \(unit)s"
    }

    public var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(planned.title)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(palette.darkCardTextPrimary)
                                .lineLimit(1)
                            if isOverdue {
                                Text("Overdue")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(AppThemePalette.primaryAccent)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(AppThemePalette.primaryAccent.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                            }
                        }
                        let dueStr = Self.dateFmt.string(from: DateMillisHelper.date(fromMillis: planned.nextDueDate))
                        Text("Due \(dueStr) • \(ruleString)")
                            .font(.system(size: 11))
                            .foregroundColor(palette.darkCardTextSecondary)
                    }
                    Spacer()
                    Text(CurrencyFormatterHelper.format(planned.amount, currency: currency))
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(planned.type == "EXPENSE" ? AppThemePalette.expenseRed : AppThemePalette.incomeGreen)
                }

                HStack {
                    Text(accountName)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(palette.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    if planned.type == "EXPENSE" {
                        if isOverdue {
                            HStack(spacing: 8) {
                                Button("Skip", action: onSkip)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(palette.darkCardTextSecondary)
                                Button("Pay", action: onPay)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 8))
                            }
                        } else {
                            Text("Upcoming")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(palette.darkCardTextSecondary)
                        }
                    } else {
                        Text("Auto-deposit")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(palette.darkCardTextSecondary)
                    }
                }
            }
            .padding(12)
            .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
