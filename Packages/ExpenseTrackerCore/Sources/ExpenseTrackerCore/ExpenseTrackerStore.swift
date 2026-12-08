import Foundation
import Combine

@MainActor
public final class ExpenseTrackerStore: ObservableObject {
    private let database: LocalDatabase
    private let defaults: UserDefaults
    private let onBudgetAlert: ((_ title: String, _ message: String) -> Void)?

    // Published State
    @Published public private(set) var expenses: [Expense] = []
    @Published public private(set) var debtsDues: [DebtDue] = []
    @Published public private(set) var accounts: [Account] = []
    @Published public private(set) var plannedTransactions: [PlannedTransaction] = []
    @Published public private(set) var analyticsSnapshot: AnalyticsSnapshot = AnalyticsEngine.buildSnapshot(expenses: [])

    @Published public var isAuthenticated: Bool
    @Published public var isFirstLaunch: Bool
    @Published public var userName: String
    @Published public var profileImagePath: String?
    @Published public var budgetLimit: Double
    @Published public var biometricsEnabled: Bool
    @Published public var hideBalance: Bool
    @Published public var hideIncome: Bool
    @Published public var themeSelection: String // "Light" or "Dark"
    @Published public var currencySymbol: String
    @Published public var notificationsLastViewedTime: Int64
    @Published public var budgetPeriodType: String // "monthly", "weekly", "custom"
    @Published public var budgetCustomStartDate: Int64
    @Published public var budgetCustomEndDate: Int64

    private enum Keys {
        static let firstLaunch = "first_launch"
        static let userName = "user_name"
        static let profileImagePath = "profile_image_uri"
        static let budgetLimit = "budget_limit"
        static let biometricsEnabled = "biometrics_enabled"
        static let hideBalance = "hide_balance"
        static let hideIncome = "hide_income"
        static let themeSelection = "theme_selection"
        static let currencySymbol = "currency_symbol"
        static let notificationsLastViewed = "notifications_last_viewed"
        static let budgetPeriodType = "budget_period_type"
        static let budgetCustomStartDate = "budget_custom_start_date"
        static let budgetCustomEndDate = "budget_custom_end_date"
    }

    public init(
        database: LocalDatabase,
        defaults: UserDefaults = .standard,
        onBudgetAlert: ((_ title: String, _ message: String) -> Void)? = nil
    ) {
        self.database = database
        self.defaults = defaults
        self.onBudgetAlert = onBudgetAlert

        let firstLaunch = defaults.object(forKey: Keys.firstLaunch) as? Bool ?? true
        let savedBiometrics = defaults.bool(forKey: Keys.biometricsEnabled)
        let savedBudget = defaults.object(forKey: Keys.budgetLimit) as? Double ?? 6000.0

        self.isFirstLaunch = firstLaunch
        self.biometricsEnabled = savedBiometrics
        self.isAuthenticated = !savedBiometrics
        self.userName = defaults.string(forKey: Keys.userName) ?? "User"
        self.profileImagePath = defaults.string(forKey: Keys.profileImagePath)
        self.budgetLimit = savedBudget
        self.hideBalance = defaults.bool(forKey: Keys.hideBalance)
        self.hideIncome = defaults.bool(forKey: Keys.hideIncome)
        self.themeSelection = defaults.string(forKey: Keys.themeSelection) ?? "Light"
        self.currencySymbol = defaults.string(forKey: Keys.currencySymbol) ?? "৳"
        self.notificationsLastViewedTime = defaults.object(forKey: Keys.notificationsLastViewed) as? Int64 ?? 0
        self.budgetPeriodType = defaults.string(forKey: Keys.budgetPeriodType) ?? "monthly"
        self.budgetCustomStartDate = defaults.object(forKey: Keys.budgetCustomStartDate) as? Int64 ?? 0
        self.budgetCustomEndDate = defaults.object(forKey: Keys.budgetCustomEndDate) as? Int64 ?? 0

        ensureCanonicalCashAccount()
        reloadAll()
        processDueIncomeTransactions()
    }

    public static func defaultDatabaseURL() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return appSupport
            .appendingPathComponent("ExpenseTracker", isDirectory: true)
            .appendingPathComponent("expense_tracker.sqlite")
    }

    // MARK: - Computed Helpers

    public var activePeriodRange: (start: Int64, end: Int64) {
        BudgetPeriodHelper.getPeriodRange(
            periodType: budgetPeriodType,
            customStart: budgetCustomStartDate,
            customEnd: budgetCustomEndDate
        )
    }

    public var activePeriodSpent: Double {
        let range = activePeriodRange
        return expenses
            .filter { $0.type == "EXPENSE" && $0.date >= range.start && $0.date <= range.end }
            .reduce(0.0) { $0 + $1.amount }
    }

    public var totalAccountsBalance: Double {
        accounts.filter(\.includeInBalance).reduce(0.0) { $0 + $1.balance }
    }

    public var hasUnreadNotifications: Bool {
        notificationsLastViewedTime == 0 || expenses.contains { $0.date > notificationsLastViewedTime }
    }

    public var existingCategories: [String] {
        var seen = Set<String>()
        var result: [String] = []
        let candidates = expenses.map { $0.category.trimmingCharacters(in: .whitespacesAndNewlines) }
            + plannedTransactions.map { $0.category.trimmingCharacters(in: .whitespacesAndNewlines) }
            + ["Food", "Other"]
        for cat in candidates where !cat.isEmpty {
            if seen.insert(cat).inserted {
                result.append(cat)
            }
        }
        return result
    }

    // MARK: - Reload & Bootstrap

    public func reloadAll() {
        accounts = database.fetchAccounts()
        expenses = database.fetchExpenses()
        debtsDues = database.fetchDebtsDues()
        plannedTransactions = database.fetchPlannedTransactions()
        analyticsSnapshot = AnalyticsEngine.buildSnapshot(expenses: expenses)
    }

    private func ensureCanonicalCashAccount() {
        let existing = database.fetchAccounts()
        let cashAccounts = existing.filter {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare("Cash") == .orderedSame
        }
        if cashAccounts.count > 1 {
            let keeper = cashAccounts.first(where: { $0.id == 1 }) ?? cashAccounts[0]
            for dup in cashAccounts where dup.id != keeper.id {
                database.reassignExpenseAccount(from: dup.id, to: keeper.id)
                database.deleteAccount(id: dup.id)
            }
        }

        if database.fetchAccount(id: 1) == nil {
            let cash = Account(
                id: 1,
                name: "Cash",
                balance: 0.0,
                colorHex: "#EA3B35",
                icon: "wallet",
                currency: currencySymbol,
                includeInBalance: true,
                displayOrder: 0
            )
            database.insertAccount(cash)
        }
    }

    public func processDueIncomeTransactions(nowMillis: Int64 = DateMillisHelper.nowMillis()) {
        let active = database.fetchPlannedTransactions().filter { $0.isActive }
        for planned in active where planned.type == "INCOME" && planned.nextDueDate <= nowMillis {
            executePlannedTransaction(planned)
        }
    }

    // MARK: - Onboarding & Preferences

    public func completeOnboarding(name: String, budget: Double, enableBiometrics: Bool, currency: String? = nil) {
        let finalName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "User" : name.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(false, forKey: Keys.firstLaunch)
        defaults.set(finalName, forKey: Keys.userName)
        defaults.set(budget, forKey: Keys.budgetLimit)
        defaults.set(enableBiometrics, forKey: Keys.biometricsEnabled)
        if let currency {
            defaults.set(currency, forKey: Keys.currencySymbol)
            currencySymbol = currency
        }

        isFirstLaunch = false
        userName = finalName
        budgetLimit = budget
        biometricsEnabled = enableBiometrics
        isAuthenticated = !enableBiometrics
    }

    public func updateUserName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        defaults.set(trimmed, forKey: Keys.userName)
        userName = trimmed
    }

    public func updateProfileImagePath(_ path: String?) {
        defaults.set(path, forKey: Keys.profileImagePath)
        profileImagePath = path
    }

    public func updateBudgetLimit(_ limit: Double) {
        defaults.set(limit, forKey: Keys.budgetLimit)
        budgetLimit = limit
    }

    public func updateBudgetPeriod(periodType: String, customStart: Int64 = 0, customEnd: Int64 = 0) {
        defaults.set(periodType, forKey: Keys.budgetPeriodType)
        defaults.set(customStart, forKey: Keys.budgetCustomStartDate)
        defaults.set(customEnd, forKey: Keys.budgetCustomEndDate)
        budgetPeriodType = periodType
        budgetCustomStartDate = customStart
        budgetCustomEndDate = customEnd
    }

    public func updateBiometricsEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.biometricsEnabled)
        biometricsEnabled = enabled
    }

    public func updateHideBalance(_ hide: Bool) {
        defaults.set(hide, forKey: Keys.hideBalance)
        hideBalance = hide
    }

    public func updateHideIncome(_ hide: Bool) {
        defaults.set(hide, forKey: Keys.hideIncome)
        hideIncome = hide
    }

    public func updateTheme(_ themeName: String) {
        defaults.set(themeName, forKey: Keys.themeSelection)
        themeSelection = themeName
    }

    public func updateCurrency(_ symbol: String) {
        defaults.set(symbol, forKey: Keys.currencySymbol)
        currencySymbol = symbol
        for acc in accounts {
            var updated = acc
            updated.currency = symbol
            database.updateAccount(updated)
        }
        reloadAll()
    }

    public func authenticate() {
        isAuthenticated = true
    }

    public func lockSession() {
        if biometricsEnabled {
            isAuthenticated = false
        }
    }

    public func markNotificationsAsRead() {
        let now = DateMillisHelper.nowMillis()
        defaults.set(now, forKey: Keys.notificationsLastViewed)
        notificationsLastViewedTime = now
    }

    // MARK: - Accounts CRUD

    public func addAccount(
        name: String,
        startingBalance: Double,
        colorHex: String,
        icon: String,
        currency: String? = nil,
        includeInBalance: Bool = true
    ) {
        let maxOrder = accounts.map(\.displayOrder).max() ?? 0
        let account = Account(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            balance: startingBalance,
            colorHex: colorHex,
            icon: icon,
            currency: currency ?? currencySymbol,
            includeInBalance: includeInBalance,
            displayOrder: maxOrder + 1
        )
        database.insertAccount(account)
        reloadAll()
    }

    public func updateAccount(_ account: Account) {
        database.updateAccount(account)
        reloadAll()
    }

    public func deleteAccount(_ account: Account) {
        guard account.id != 1 else { return } // Protect default Cash account
        database.deleteAccount(id: account.id)
        reloadAll()
    }

    public func updateAccountsOrder(_ reordered: [Account]) {
        for (idx, acc) in reordered.enumerated() {
            var updated = acc
            updated.displayOrder = idx
            database.updateAccount(updated)
        }
        reloadAll()
    }

    // MARK: - Expenses & Transfers

    public func addExpense(
        amount: Double,
        description: String,
        category: String,
        type: String = "EXPENSE",
        accountId: Int? = nil,
        toAccountId: Int? = nil,
        tags: String = "",
        dateMillis: Int64 = DateMillisHelper.nowMillis()
    ) {
        guard amount > 0 else { return }
        let resolvedAccountId = accountId ?? accounts.first?.id ?? 1

        let range = activePeriodRange
        let oldPeriodTotal = expenses
            .filter { $0.type == "EXPENSE" && $0.date >= range.start && $0.date <= range.end }
            .reduce(0.0) { $0 + $1.amount }
        let newPeriodTotal = type == "EXPENSE" ? oldPeriodTotal + amount : oldPeriodTotal

        let newExpense = Expense(
            amount: amount,
            description: description,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Other" : category.trimmingCharacters(in: .whitespacesAndNewlines),
            date: dateMillis,
            type: type,
            accountId: resolvedAccountId,
            toAccountId: toAccountId,
            tags: tags
        )
        database.insertExpense(newExpense)

        if type == "TRANSFER", let toAccId = toAccountId {
            if var fromAcc = database.fetchAccount(id: resolvedAccountId) {
                fromAcc.balance -= amount
                database.updateAccount(fromAcc)
            }
            if var toAcc = database.fetchAccount(id: toAccId) {
                toAcc.balance += amount
                database.updateAccount(toAcc)
            }
        } else if type == "INCOME" {
            if var acc = database.fetchAccount(id: resolvedAccountId) {
                acc.balance += amount
                database.updateAccount(acc)
            }
        } else {
            if var acc = database.fetchAccount(id: resolvedAccountId) {
                acc.balance -= amount
                database.updateAccount(acc)
            }
        }

        reloadAll()

        if type == "EXPENSE" {
            checkAndTriggerBudgetAlert(
                periodType: budgetPeriodType,
                oldTotal: oldPeriodTotal,
                newTotal: newPeriodTotal,
                limit: budgetLimit
            )
        }
    }

    public func deleteExpense(id: Int) {
        if let exp = expenses.first(where: { $0.id == id }) {
            let accId = exp.accountId ?? 1
            if exp.type == "TRANSFER", let toAccId = exp.toAccountId {
                if var fromAcc = database.fetchAccount(id: accId) {
                    fromAcc.balance += exp.amount
                    database.updateAccount(fromAcc)
                }
                if var toAcc = database.fetchAccount(id: toAccId) {
                    toAcc.balance -= exp.amount
                    database.updateAccount(toAcc)
                }
            } else if exp.type == "INCOME" {
                if var acc = database.fetchAccount(id: accId) {
                    acc.balance -= exp.amount
                    database.updateAccount(acc)
                }
            } else {
                if var acc = database.fetchAccount(id: accId) {
                    acc.balance += exp.amount
                    database.updateAccount(acc)
                }
            }
        }
        database.deleteExpense(id: id)
        reloadAll()
    }

    private func checkAndTriggerBudgetAlert(
        periodType: String,
        oldTotal: Double,
        newTotal: Double,
        limit: Double
    ) {
        guard limit > 0 else { return }
        if newTotal > limit && oldTotal <= limit {
            let lim = CurrencyFormatterHelper.format(limit, currency: currencySymbol)
            let tot = CurrencyFormatterHelper.format(newTotal, currency: currencySymbol)
            onBudgetAlert?(
                "Budget Overrun",
                "Alert: You have exceeded your \(periodType) budget limit of \(lim)! Total spent is now \(tot)."
            )
        } else if newTotal >= limit * 0.8 && oldTotal < limit * 0.8 && newTotal <= limit {
            let lim = CurrencyFormatterHelper.format(limit, currency: currencySymbol)
            let tot = CurrencyFormatterHelper.format(newTotal, currency: currencySymbol)
            onBudgetAlert?(
                "High Spending Alert",
                "Warning: You have used over 80% of your \(periodType) budget limit (\(tot) of \(lim) used)."
            )
        }
    }

    // MARK: - Planned Transactions

    public func addPlannedTransaction(
        title: String,
        amount: Double,
        category: String,
        type: String,
        accountId: Int,
        startDate: Int64,
        intervalType: String,
        intervalN: Int,
        oneTime: Bool,
        description: String = ""
    ) {
        let pt = PlannedTransaction(
            title: title,
            amount: amount,
            category: category,
            type: type,
            accountId: accountId,
            startDate: startDate,
            intervalType: intervalType,
            intervalN: max(1, intervalN),
            oneTime: oneTime,
            nextDueDate: startDate,
            isActive: true,
            description: description
        )
        database.insertPlannedTransaction(pt)
        reloadAll()
        if type == "INCOME" && startDate <= DateMillisHelper.nowMillis() {
            processDueIncomeTransactions()
        }
    }

    public func updatePlannedTransaction(_ planned: PlannedTransaction) {
        database.updatePlannedTransaction(planned)
        reloadAll()
    }

    public func deletePlannedTransaction(_ planned: PlannedTransaction) {
        database.deletePlannedTransaction(id: planned.id)
        reloadAll()
    }

    public func executePlannedTransaction(_ planned: PlannedTransaction) {
        addExpense(
            amount: planned.amount,
            description: planned.title,
            category: planned.category,
            type: planned.type,
            accountId: planned.accountId,
            tags: "planned"
        )
        var updated = planned
        if planned.oneTime {
            updated.isActive = false
        } else {
            updated.nextDueDate = Self.calculateNextDueDate(
                currentNextDue: planned.nextDueDate,
                intervalType: planned.intervalType,
                intervalN: planned.intervalN
            )
        }
        database.updatePlannedTransaction(updated)
        reloadAll()
    }

    public func skipPlannedTransaction(_ planned: PlannedTransaction) {
        var updated = planned
        if planned.oneTime {
            updated.isActive = false
        } else {
            updated.nextDueDate = Self.calculateNextDueDate(
                currentNextDue: planned.nextDueDate,
                intervalType: planned.intervalType,
                intervalN: planned.intervalN
            )
        }
        database.updatePlannedTransaction(updated)
        reloadAll()
    }

    public static func calculateNextDueDate(
        currentNextDue: Int64,
        intervalType: String,
        intervalN: Int,
        calendar: Calendar = .current
    ) -> Int64 {
        let base = DateMillisHelper.date(fromMillis: currentNextDue)
        let n = max(1, intervalN)
        let component: Calendar.Component
        switch intervalType {
        case "DAY": component = .day
        case "WEEK": component = .weekOfYear
        case "YEAR": component = .year
        default: component = .month
        }
        let next = calendar.date(byAdding: component, value: n, to: base) ?? base
        return DateMillisHelper.millis(fromDate: next)
    }

    // MARK: - Debts & Dues

    public func addDebtDue(
        personName: String,
        amount: Double,
        description: String,
        type: String,
        dueDate: Int64?,
        accountId: Int?,
        addToAccountNow: Bool = false
    ) {
        let item = DebtDue(
            personName: personName,
            amount: amount,
            description: description,
            date: DateMillisHelper.nowMillis(),
            dueDate: dueDate,
            type: type,
            isCleared: false,
            accountId: accountId
        )
        database.insertDebtDue(item)

        if addToAccountNow, let accountId {
            if type == "DEBT" {
                addExpense(
                    amount: amount,
                    description: "Debt received from: \(personName) (\(description))",
                    category: "Debt Received",
                    type: "INCOME",
                    accountId: accountId
                )
            } else {
                addExpense(
                    amount: amount,
                    description: "Lent to: \(personName) (\(description))",
                    category: "Debt Lent",
                    type: "EXPENSE",
                    accountId: accountId
                )
            }
        } else {
            reloadAll()
        }
    }

    public func settleDebtDuePartial(
        debtDue: DebtDue,
        paidAmount: Double,
        logAsTransaction: Bool,
        accountId: Int = 1
    ) {
        guard paidAmount > 0 else { return }
        var updated = debtDue
        if paidAmount >= debtDue.amount {
            updated.isCleared = true
        } else {
            updated.amount = debtDue.amount - paidAmount
        }
        database.updateDebtDue(updated)

        if logAsTransaction {
            if debtDue.type == "DEBT" {
                addExpense(
                    amount: paidAmount,
                    description: "Repaid: \(debtDue.personName) (\(debtDue.description))",
                    category: "Debt Repayment",
                    type: "EXPENSE",
                    accountId: accountId
                )
            } else {
                addExpense(
                    amount: paidAmount,
                    description: "Collected from: \(debtDue.personName) (\(debtDue.description))",
                    category: "Debt Received",
                    type: "INCOME",
                    accountId: accountId
                )
            }
        } else {
            reloadAll()
        }
    }

    public func deleteDebtDue(id: Int) {
        database.deleteDebtDue(id: id)
        reloadAll()
    }

    // MARK: - Import / Export

    public func importExcelOrCSV(data: Data) -> Int {
        let parsed = ExcelHelper.importAllData(data: data)
        return applyImportedData(parsed)
    }

    public func importJSONBackup(data: Data) -> Int {
        guard let backup = JSONBackupHelper.decodeBackup(from: data) else { return 0 }
        var count = 0
        var accountMap: [String: Int] = [:]
        for existing in database.fetchAccounts() {
            accountMap[existing.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = existing.id
        }

        var oldIdToNewId: [Int: Int] = [:]
        for acc in backup.accounts {
            let key = acc.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if let existingId = accountMap[key], var existingAcc = database.fetchAccount(id: existingId) {
                existingAcc.balance = acc.balance
                existingAcc.colorHex = acc.colorHex
                existingAcc.icon = acc.icon
                existingAcc.currency = acc.currency
                existingAcc.includeInBalance = acc.includeInBalance
                existingAcc.displayOrder = acc.displayOrder
                database.updateAccount(existingAcc)
                oldIdToNewId[acc.id] = existingId
            } else {
                var insertAcc = acc
                insertAcc.id = 0
                let newId = database.insertAccount(insertAcc)
                accountMap[key] = newId
                oldIdToNewId[acc.id] = newId
                count += 1
            }
        }

        for exp in backup.expenses {
            var insertExp = exp
            insertExp.id = 0
            if let oldAcc = exp.accountId {
                insertExp.accountId = oldIdToNewId[oldAcc] ?? oldAcc
            }
            if let oldTo = exp.toAccountId {
                insertExp.toAccountId = oldIdToNewId[oldTo] ?? oldTo
            }
            database.insertExpense(insertExp)
            count += 1
        }

        for debt in backup.debtsDues {
            var insertDebt = debt
            insertDebt.id = 0
            if let oldAcc = debt.accountId {
                insertDebt.accountId = oldIdToNewId[oldAcc] ?? oldAcc
            }
            database.insertDebtDue(insertDebt)
            count += 1
        }

        for pt in backup.plannedTransactions {
            var insertPt = pt
            insertPt.id = 0
            insertPt.accountId = oldIdToNewId[pt.accountId] ?? pt.accountId
            database.insertPlannedTransaction(insertPt)
            count += 1
        }

        reloadAll()
        return count
    }

    @discardableResult
    public func applyImportedData(_ importData: ExcelHelper.AppImportData) -> Int {
        var importedCount = 0
        var accountMap: [String: Int] = [:]

        for acc in database.fetchAccounts() {
            accountMap[acc.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = acc.id
        }

        for acc in importData.accounts {
            let key = acc.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if let existingId = accountMap[key], var existingAcc = database.fetchAccount(id: existingId) {
                existingAcc.balance = acc.balance
                existingAcc.colorHex = acc.colorHex
                existingAcc.icon = acc.icon
                existingAcc.currency = acc.currency
                existingAcc.includeInBalance = acc.includeInBalance
                existingAcc.displayOrder = acc.displayOrder
                database.updateAccount(existingAcc)
            } else {
                var newAcc = acc
                newAcc.id = 0
                let newId = database.insertAccount(newAcc)
                accountMap[key] = newId
                importedCount += 1
            }
        }

        let defaultAccountId = accountMap["cash"] ?? accountMap.values.first ?? 1

        for rawExp in importData.rawExpenses {
            let accKey = rawExp.accountName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let accId = accountMap[accKey] ?? defaultAccountId
            let toKey = rawExp.toAccountName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let toAccId = toKey.isEmpty ? nil : accountMap[toKey]

            let expense = Expense(
                amount: rawExp.amount,
                description: rawExp.description,
                category: rawExp.category,
                date: rawExp.date,
                type: rawExp.type,
                accountId: accId,
                toAccountId: toAccId,
                tags: rawExp.tags
            )
            database.insertExpense(expense)

            if importData.accounts.isEmpty {
                if expense.type == "INCOME", var acc = database.fetchAccount(id: accId) {
                    acc.balance += expense.amount
                    database.updateAccount(acc)
                } else if expense.type == "EXPENSE", var acc = database.fetchAccount(id: accId) {
                    acc.balance -= expense.amount
                    database.updateAccount(acc)
                }
            }
            importedCount += 1
        }

        for debt in importData.debtsDues {
            var newDebt = debt
            newDebt.id = 0
            database.insertDebtDue(newDebt)
            importedCount += 1
        }

        for rawPlanned in importData.rawPlanned {
            let accKey = rawPlanned.accountName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let accId = accountMap[accKey] ?? defaultAccountId
            let planned = PlannedTransaction(
                title: rawPlanned.title,
                amount: rawPlanned.amount,
                category: rawPlanned.category,
                type: rawPlanned.type,
                accountId: accId,
                startDate: rawPlanned.startDate,
                intervalType: rawPlanned.intervalType,
                intervalN: rawPlanned.intervalN,
                oneTime: rawPlanned.oneTime,
                nextDueDate: rawPlanned.nextDueDate,
                isActive: rawPlanned.isActive,
                description: rawPlanned.description
            )
            database.insertPlannedTransaction(planned)
            importedCount += 1
        }

        reloadAll()
        return importedCount
    }

    public func exportXLSXData() -> Data {
        ExcelHelper.exportAllData(
            accounts: accounts,
            expenses: expenses,
            debtsDues: debtsDues,
            plannedTransactions: plannedTransactions
        )
    }

    public func exportCSVData() -> Data {
        ExcelHelper.exportCSV(accounts: accounts, expenses: expenses)
    }

    public func exportJSONData() throws -> Data {
        let envelope = AppBackupEnvelope(
            userName: userName,
            budgetLimit: budgetLimit,
            budgetPeriodType: budgetPeriodType,
            currency: currencySymbol,
            accounts: accounts,
            expenses: expenses,
            debtsDues: debtsDues,
            plannedTransactions: plannedTransactions
        )
        return try JSONBackupHelper.encodeBackup(envelope)
    }

    // MARK: - Reset

    public func resetAllData() {
        try? database.clearAllTables()
        let allKeys = [
            Keys.firstLaunch, Keys.userName, Keys.profileImagePath, Keys.budgetLimit,
            Keys.biometricsEnabled, Keys.hideBalance, Keys.hideIncome, Keys.themeSelection,
            Keys.currencySymbol, Keys.notificationsLastViewed, Keys.budgetPeriodType,
            Keys.budgetCustomStartDate, Keys.budgetCustomEndDate
        ]
        for key in allKeys {
            defaults.removeObject(forKey: key)
        }

        isFirstLaunch = true
        userName = "User"
        profileImagePath = nil
        budgetLimit = 6000.0
        biometricsEnabled = false
        hideBalance = false
        hideIncome = false
        themeSelection = "Light"
        currencySymbol = "৳"
        isAuthenticated = true
        notificationsLastViewedTime = 0
        budgetPeriodType = "monthly"
        budgetCustomStartDate = 0
        budgetCustomEndDate = 0

        ensureCanonicalCashAccount()
        reloadAll()
    }
}
