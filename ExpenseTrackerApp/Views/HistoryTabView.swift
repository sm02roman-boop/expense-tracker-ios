import SwiftUI
import ExpenseTrackerCore

public struct HistoryTabView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore
    @Binding public var activeSection: String

    public let onAddPlanned: () -> Void
    public let onEditPlanned: (PlannedTransaction) -> Void

    @State private var searchQuery = ""
    @State private var showFilterPanel = false
    @State private var selectedCategory = "All"
    @State private var sortBy = "date_desc"
    @State private var dateFilter = "all"
    @State private var amountFilter = "all"
    @State private var groupByOption = "none"
    @State private var customStart = Date().addingTimeInterval(-30 * 86400)
    @State private var customEnd = Date()
    @State private var expenseToDelete: Expense?

    public init(
        store: ExpenseTrackerStore,
        activeSection: Binding<String>,
        onAddPlanned: @escaping () -> Void,
        onEditPlanned: @escaping (PlannedTransaction) -> Void
    ) {
        self.store = store
        self._activeSection = activeSection
        self.onAddPlanned = onAddPlanned
        self.onEditPlanned = onEditPlanned
    }

    private var baseExpenses: [Expense] {
        store.hideIncome ? store.expenses.filter { $0.type != "INCOME" } : store.expenses
    }

    private var categories: [String] {
        var seen = Set<String>(["All"])
        var list = ["All"]
        for exp in baseExpenses {
            if seen.insert(exp.category).inserted {
                list.append(exp.category)
            }
        }
        return list
    }

    private var isFilterActive: Bool {
        dateFilter != "all" || amountFilter != "all" || sortBy != "date_desc" || selectedCategory != "All" || groupByOption != "none"
    }

    private var filteredExpenses: [Expense] {
        let cal = Calendar.current
        let now = Date()
        let todayStart = DateMillisHelper.millis(fromDate: cal.startOfDay(for: now))

        var weekCal = cal
        weekCal.firstWeekday = 1
        let weekday = weekCal.component(.weekday, from: now)
        let weekStart = DateMillisHelper.millis(fromDate: weekCal.date(byAdding: .day, value: -(weekday - 1), to: weekCal.startOfDay(for: now)) ?? now)

        let monthComps = cal.dateComponents([.year, .month], from: now)
        let monthStart = DateMillisHelper.millis(fromDate: cal.date(from: monthComps) ?? cal.startOfDay(for: now))

        let customStartMs = DateMillisHelper.millis(fromDate: cal.startOfDay(for: customStart))
        let customEndMs = DateMillisHelper.millis(fromDate: cal.startOfDay(for: customEnd).addingTimeInterval(86399))

        return baseExpenses.filter { exp in
            let matchesSearch = searchQuery.isEmpty
                || exp.description.localizedCaseInsensitiveContains(searchQuery)
                || exp.category.localizedCaseInsensitiveContains(searchQuery)
                || exp.tags.localizedCaseInsensitiveContains(searchQuery)
            let matchesCat = selectedCategory == "All" || exp.category == selectedCategory
            let matchesDate: Bool = {
                switch dateFilter {
                case "today": return exp.date >= todayStart
                case "week": return exp.date >= weekStart
                case "month": return exp.date >= monthStart
                case "custom": return exp.date >= customStartMs && exp.date <= customEndMs
                default: return true
                }
            }()
            let matchesAmount: Bool = {
                switch amountFilter {
                case "low": return exp.amount < 500
                case "medium": return exp.amount >= 500 && exp.amount <= 2000
                case "high": return exp.amount > 2000
                default: return true
                }
            }()
            return matchesSearch && matchesCat && matchesDate && matchesAmount
        }.sorted { a, b in
            switch sortBy {
            case "date_asc": return a.date < b.date
            case "amount_desc": return a.amount > b.amount
            case "amount_asc": return a.amount < b.amount
            default: return a.date > b.date
            }
        }
    }

    private var groupedExpenses: [(title: String, items: [Expense])] {
        let items = filteredExpenses
        if groupByOption == "none" { return [] }

        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        if groupByOption == "weekly" {
            df.dateFormat = "'Week of' MMM dd, yyyy"
        } else if groupByOption == "yearly" {
            df.dateFormat = "yyyy"
        } else {
            df.dateFormat = "MMMM yyyy"
        }

        let cal = Calendar.current
        var orderedKeys: [String] = []
        var dict: [String: [Expense]] = [:]

        for exp in items {
            let date = DateMillisHelper.date(fromMillis: exp.date)
            let key: String
            if groupByOption == "weekly" {
                let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
                let weekStart = cal.date(from: comps) ?? date
                key = df.string(from: weekStart)
            } else {
                key = df.string(from: date)
            }
            if dict[key] == nil {
                orderedKeys.append(key)
            }
            dict[key, default: []].append(exp)
        }

        return orderedKeys.map { ($0, dict[$0] ?? []) }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Ledger & Logs")
                    .font(.system(size: 24, weight: .black))
                    .tracking(-0.5)
                    .foregroundColor(palette.textPrimary)

                // Sub-Navigation Tabs
                HStack(spacing: 4) {
                    ForEach([
                        ("transactions", "Transactions"),
                        ("debts", "Debts"),
                        ("dues", "Receivables"),
                        ("planned", "Planned")
                    ], id: \.0) { key, label in
                        let selected = activeSection == key
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                activeSection = key
                            }
                        } label: {
                            Text(label)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(selected ? .white : palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(selected ? AppThemePalette.primaryAccent : .clear, in: RoundedRectangle(cornerRadius: 10))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 14))

                if activeSection == "transactions" {
                    transactionsSection
                } else if activeSection == "debts" {
                    DebtsSectionView(
                        type: "DEBT",
                        debtsDues: store.debtsDues,
                        accounts: store.accounts,
                        currency: store.currencySymbol,
                        onSettle: { item, paid, logTx, accId in
                            store.settleDebtDuePartial(debtDue: item, paidAmount: paid, logAsTransaction: logTx, accountId: accId)
                        },
                        onDelete: { id in store.deleteDebtDue(id: id) }
                    )
                } else if activeSection == "dues" {
                    DebtsSectionView(
                        type: "DUE",
                        debtsDues: store.debtsDues,
                        accounts: store.accounts,
                        currency: store.currencySymbol,
                        onSettle: { item, paid, logTx, accId in
                            store.settleDebtDuePartial(debtDue: item, paidAmount: paid, logAsTransaction: logTx, accountId: accId)
                        },
                        onDelete: { id in store.deleteDebtDue(id: id) }
                    )
                } else {
                    plannedSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 108)
        }
        .background(palette.background.ignoresSafeArea())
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

    private var transactionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Search & Filter Toggle
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(palette.textSecondary)
                TextField("Search logs or #tags...", text: $searchQuery)
                    .foregroundColor(palette.textPrimary)
                Button {
                    withAnimation(.spring(response: 0.3)) { showFilterPanel.toggle() }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(isFilterActive ? AppThemePalette.primaryAccent : palette.textPrimary)
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 14))

            if showFilterPanel {
                filterPanel
            }

            // Category Quick Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.self) { cat in
                        let selected = selectedCategory == cat
                        Button {
                            selectedCategory = cat
                        } label: {
                            Text(cat)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(selected ? .white : palette.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(selected ? AppThemePalette.primaryAccent : palette.cardSurface, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if filteredExpenses.isEmpty {
                Text("No transactions match your search or filters.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20))
            } else if groupByOption == "none" {
                VStack(spacing: 8) {
                    ForEach(filteredExpenses) { exp in
                        ExpenseItemRow(
                            expense: exp,
                            accounts: store.accounts,
                            currency: store.currencySymbol,
                            onDelete: { expenseToDelete = exp }
                        )
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(groupedExpenses, id: \.title) { group in
                        let groupSpent = group.items.filter { $0.type == "EXPENSE" }.reduce(0.0) { $0 + $1.amount }
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(group.title)
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Text("Spent: \(CurrencyFormatterHelper.format(groupSpent, currency: store.currencySymbol, decimals: 0))")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(AppThemePalette.primaryAccent)
                            }
                            .padding(.horizontal, 4)

                            ForEach(group.items) { exp in
                                ExpenseItemRow(
                                    expense: exp,
                                    accounts: store.accounts,
                                    currency: store.currencySymbol,
                                    onDelete: { expenseToDelete = exp }
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    private var filterPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Filters & Grouping")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                Spacer()
                Button("Clear All") {
                    sortBy = "date_desc"
                    dateFilter = "all"
                    amountFilter = "all"
                    selectedCategory = "All"
                    groupByOption = "none"
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(AppThemePalette.primaryAccent)
            }

            HStack(spacing: 8) {
                Menu {
                    Button("Newest") { sortBy = "date_desc" }
                    Button("Oldest") { sortBy = "date_asc" }
                    Button("Amount: High") { sortBy = "amount_desc" }
                    Button("Amount: Low") { sortBy = "amount_asc" }
                } label: {
                    filterChipLabel(icon: "arrow.up.arrow.down", text: sortLabel)
                }

                Menu {
                    Button("All Dates") { dateFilter = "all" }
                    Button("Today") { dateFilter = "today" }
                    Button("This Week") { dateFilter = "week" }
                    Button("This Month") { dateFilter = "month" }
                    Button("Custom Range") { dateFilter = "custom" }
                } label: {
                    filterChipLabel(icon: "calendar", text: dateFilterLabel)
                }
            }

            HStack(spacing: 8) {
                Menu {
                    Button("All Amounts") { amountFilter = "all" }
                    Button("< 500") { amountFilter = "low" }
                    Button("500 - 2000") { amountFilter = "medium" }
                    Button("> 2000") { amountFilter = "high" }
                } label: {
                    filterChipLabel(icon: "banknote", text: amountFilterLabel)
                }

                Menu {
                    Button("No Grouping") { groupByOption = "none" }
                    Button("Weekly") { groupByOption = "weekly" }
                    Button("Monthly") { groupByOption = "monthly" }
                    Button("Yearly") { groupByOption = "yearly" }
                } label: {
                    filterChipLabel(icon: "rectangle.3.group", text: groupLabel)
                }
            }

            if dateFilter == "custom" {
                VStack(spacing: 8) {
                    DatePicker("From", selection: $customStart, displayedComponents: .date)
                    DatePicker("To", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }
                .font(.system(size: 12, weight: .bold))
                .tint(AppThemePalette.primaryAccent)
            }
        }
        .padding(14)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16))
    }

    private func filterChipLabel(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(AppThemePalette.primaryAccent)
            Text(text)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(palette.textPrimary)
            Spacer()
            Image(systemName: "chevron.down")
                .font(.system(size: 9))
                .foregroundColor(palette.textSecondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(palette.background, in: RoundedRectangle(cornerRadius: 10))
    }

    private var sortLabel: String {
        switch sortBy {
        case "date_asc": return "Oldest"
        case "amount_desc": return "High-Low"
        case "amount_asc": return "Low-High"
        default: return "Newest"
        }
    }

    private var dateFilterLabel: String {
        switch dateFilter {
        case "today": return "Today"
        case "week": return "This Week"
        case "month": return "This Month"
        case "custom": return "Custom"
        default: return "All Dates"
        }
    }

    private var amountFilterLabel: String {
        switch amountFilter {
        case "low": return "< 500"
        case "medium": return "500-2000"
        case "high": return "> 2000"
        default: return "Any Amount"
        }
    }

    private var groupLabel: String {
        switch groupByOption {
        case "weekly": return "By Week"
        case "monthly": return "By Month"
        case "yearly": return "By Year"
        default: return "No Group"
        }
    }

    private var plannedSection: some View {
        let nowMs = DateMillisHelper.nowMillis()
        let active = store.plannedTransactions.filter(\.isActive)
        let inactive = store.plannedTransactions.filter { !$0.isActive }

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Recurring & Scheduled")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                Spacer()
                Button(action: onAddPlanned) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Schedule")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(AppThemePalette.primaryAccent, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if store.plannedTransactions.isEmpty {
                Text("No scheduled transactions yet. Tap Schedule to automate bills or salary deposits.")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20))
            } else {
                ForEach(active) { pt in
                    let accName = store.accounts.first(where: { $0.id == pt.accountId })?.name ?? "Cash"
                    PlannedTransactionRowCard(
                        planned: pt,
                        accountName: accName,
                        currency: store.currencySymbol,
                        isOverdue: pt.nextDueDate < nowMs,
                        onPay: { store.executePlannedTransaction(pt) },
                        onSkip: { store.skipPlannedTransaction(pt) },
                        onTap: { onEditPlanned(pt) }
                    )
                }

                if !inactive.isEmpty {
                    Text("COMPLETED")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1)
                        .foregroundColor(palette.textSecondary)
                        .padding(.top, 8)
                    ForEach(inactive) { pt in
                        let accName = store.accounts.first(where: { $0.id == pt.accountId })?.name ?? "Cash"
                        PlannedTransactionRowCard(
                            planned: pt,
                            accountName: accName,
                            currency: store.currencySymbol,
                            isOverdue: false,
                            onPay: {},
                            onSkip: {},
                            onTap: { onEditPlanned(pt) }
                        )
                        .opacity(0.6)
                    }
                }
            }
        }
    }
}
