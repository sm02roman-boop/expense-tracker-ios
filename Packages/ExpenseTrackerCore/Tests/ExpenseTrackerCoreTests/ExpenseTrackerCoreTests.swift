import Foundation
import Testing
@testable import ExpenseTrackerCore

@Suite("ExpenseTrackerCore Tests")
struct ExpenseTrackerCoreTests {
    private func makeContext() throws -> (tempDir: URL, dbURL: URL, defaults: UserDefaults, suiteName: String) {
        let suiteName = "ExpenseTrackerCoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let dbURL = tempDir.appendingPathComponent("test.sqlite")
        return (tempDir, dbURL, defaults, suiteName)
    }

    private func cleanup(_ ctx: (tempDir: URL, dbURL: URL, defaults: UserDefaults, suiteName: String)) {
        ctx.defaults.removePersistentDomain(forName: ctx.suiteName)
        try? FileManager.default.removeItem(at: ctx.tempDir)
    }

    @Test("MathEvaluator evaluates expressions and operator precedence")
    func mathEvaluatorBasicAndPrecedence() {
        #expect(MathEvaluator.evaluate("150 + 45 * 2") == 240.0)
        #expect(MathEvaluator.evaluate("(150 + 45) * 2") == 390.0)
        #expect(MathEvaluator.evaluate("2500 / 4 + 120") == 745.0)
        #expect(MathEvaluator.evaluate("৳1,200 + $300") == 1500.0)
        #expect(MathEvaluator.evaluate("-50 + 125.5") == 75.5)
    }

    @Test("MathEvaluator handles invalid inputs and division by zero")
    func mathEvaluatorEdgeCases() {
        #expect(MathEvaluator.evaluate("") == nil)
        #expect(MathEvaluator.evaluate("250 +") == nil)
        #expect(MathEvaluator.evaluate("100 / 0") == nil)
        #expect(MathEvaluator.evaluate("abc") == nil)
    }

    @Test("BudgetPeriodHelper computes monthly projection and savings")
    func budgetPeriodProjection() {
        let cal = Calendar(identifier: .gregorian)
        var comps = DateComponents(year: 2026, month: 6, day: 15, hour: 12)
        let refDate = cal.date(from: comps)!
        let nowMillis = DateMillisHelper.millis(fromDate: refDate)

        comps.day = 5
        let exp1Date = DateMillisHelper.millis(fromDate: cal.date(from: comps)!)
        comps.day = 10
        let exp2Date = DateMillisHelper.millis(fromDate: cal.date(from: comps)!)

        let expenses = [
            Expense(id: 1, amount: 1500, description: "Food", category: "Food", date: exp1Date, type: "EXPENSE"),
            Expense(id: 2, amount: 1500, description: "Bills", category: "Bills", date: exp2Date, type: "EXPENSE"),
            Expense(id: 3, amount: 5000, description: "Salary", category: "Salary", date: exp1Date, type: "INCOME")
        ]

        let proj = BudgetPeriodHelper.getPeriodProjection(
            expenses: expenses,
            budgetLimit: 10000,
            periodType: "monthly",
            customStart: 0,
            customEnd: 0,
            nowMillis: nowMillis,
            calendar: cal
        )

        #expect(abs(proj.spent - 3000.0) < 0.01)
        #expect(proj.daysTotal == 30)
        #expect(proj.daysElapsed == 15)
        #expect(abs(proj.dailyRate - 200.0) < 0.01)
        #expect(abs(proj.projected - 6000.0) < 0.01)
        #expect(abs(proj.predictedSavings - 4000.0) < 0.01)
    }

    @Test("Account creation, income, expense, transfer, and reversal")
    @MainActor
    func accountTransactionsAndTransfers() throws {
        let ctx = try makeContext()
        defer { cleanup(ctx) }

        let db = try LocalDatabase(databaseURL: ctx.dbURL)
        let store = ExpenseTrackerStore(database: db, defaults: ctx.defaults)

        #expect(store.accounts.count == 1)
        #expect(store.accounts.first?.name == "Cash")

        store.addAccount(name: "City Bank", startingBalance: 10000, colorHex: "#2196F3", icon: "bank:City Bank")
        #expect(store.accounts.count == 2)
        let bankId = try #require(store.accounts.first(where: { $0.name == "City Bank" })?.id)

        store.addExpense(amount: 5000, description: "Freelance", category: "Freelance", type: "INCOME", accountId: 1)
        #expect(abs((store.accounts.first(where: { $0.id == 1 })?.balance ?? -1) - 5000) < 0.01)

        store.addExpense(amount: 1200, description: "Groceries", category: "Food", type: "EXPENSE", accountId: bankId)
        #expect(abs((store.accounts.first(where: { $0.id == bankId })?.balance ?? -1) - 8800) < 0.01)

        store.addExpense(amount: 2000, description: "ATM", category: "Transfer", type: "TRANSFER", accountId: bankId, toAccountId: 1)
        #expect(abs((store.accounts.first(where: { $0.id == bankId })?.balance ?? -1) - 6800) < 0.01)
        #expect(abs((store.accounts.first(where: { $0.id == 1 })?.balance ?? -1) - 7000) < 0.01)
        #expect(abs(store.totalAccountsBalance - 13800) < 0.01)

        let transferId = try #require(store.expenses.first(where: { $0.type == "TRANSFER" })?.id)
        store.deleteExpense(id: transferId)
        #expect(abs((store.accounts.first(where: { $0.id == bankId })?.balance ?? -1) - 8800) < 0.01)
        #expect(abs((store.accounts.first(where: { $0.id == 1 })?.balance ?? -1) - 5000) < 0.01)
    }

    @Test("Budget 80% warning and 100% overrun alerts")
    @MainActor
    func budgetOverrunAlerts() throws {
        let ctx = try makeContext()
        defer { cleanup(ctx) }

        let db = try LocalDatabase(databaseURL: ctx.dbURL)
        var alerts: [(String, String)] = []
        let store = ExpenseTrackerStore(database: db, defaults: ctx.defaults) { title, msg in
            alerts.append((title, msg))
        }
        store.updateBudgetLimit(1000)

        store.addExpense(amount: 850, description: "Dinner", category: "Food")
        #expect(alerts.last?.0 == "High Spending Alert")

        store.addExpense(amount: 250, description: "Taxi", category: "Travel")
        #expect(alerts.last?.0 == "Budget Overrun")
    }

    @Test("Debts & receivables partial and full settlement")
    @MainActor
    func debtsPartialAndFullSettlement() throws {
        let ctx = try makeContext()
        defer { cleanup(ctx) }

        let db = try LocalDatabase(databaseURL: ctx.dbURL)
        let store = ExpenseTrackerStore(database: db, defaults: ctx.defaults)

        store.addDebtDue(personName: "Alice", amount: 1000, description: "Dinner split", type: "DUE", dueDate: nil, accountId: 1, addToAccountNow: false)
        #expect(store.debtsDues.count == 1)
        let due = store.debtsDues[0]

        store.settleDebtDuePartial(debtDue: due, paidAmount: 400, logAsTransaction: true, accountId: 1)
        #expect(abs(store.debtsDues[0].amount - 600) < 0.01)
        #expect(store.debtsDues[0].isCleared == false)
        #expect(abs((store.accounts.first?.balance ?? -1) - 400) < 0.01)

        store.settleDebtDuePartial(debtDue: store.debtsDues[0], paidAmount: 600, logAsTransaction: true, accountId: 1)
        #expect(store.debtsDues[0].isCleared == true)
        #expect(abs((store.accounts.first?.balance ?? -1) - 1000) < 0.01)
    }

    @Test("XLSX export and import round-trip")
    @MainActor
    func xlsxRoundTrip() throws {
        let ctx = try makeContext()
        defer { cleanup(ctx) }

        let db1 = try LocalDatabase(databaseURL: ctx.dbURL)
        let store1 = ExpenseTrackerStore(database: db1, defaults: ctx.defaults)
        store1.addAccount(name: "bKash", startingBalance: 2500, colorHex: "#EC4899", icon: "mobile_bkash")
        let bkashId = try #require(store1.accounts.first(where: { $0.name == "bKash" })?.id)
        store1.addExpense(amount: 320, description: "Coffee", category: "Food", type: "EXPENSE", accountId: bkashId, tags: "cafe,morning")
        store1.addDebtDue(personName: "Bob", amount: 500, description: "Loan", type: "DEBT", dueDate: nil, accountId: 1)
        store1.addPlannedTransaction(title: "Internet", amount: 1000, category: "Bills", type: "EXPENSE", accountId: bkashId, startDate: DateMillisHelper.nowMillis() + 86_400_000, intervalType: "MONTH", intervalN: 1, oneTime: false)

        let xlsxData = store1.exportXLSXData()
        #expect(xlsxData.count > 100)

        let db2URL = ctx.tempDir.appendingPathComponent("test2.sqlite")
        let db2 = try LocalDatabase(databaseURL: db2URL)
        let store2 = ExpenseTrackerStore(database: db2, defaults: ctx.defaults)
        let importedCount = store2.importExcelOrCSV(data: xlsxData)
        #expect(importedCount >= 4)

        #expect(store2.accounts.contains(where: { $0.name == "bKash" }))
        #expect(abs((store2.expenses.first(where: { $0.description == "Coffee" })?.amount ?? 0) - 320) < 0.01)
        #expect(store2.debtsDues.first?.personName == "Bob")
        #expect(store2.plannedTransactions.first?.title == "Internet")
    }

    @Test("JSON backup export and decode round-trip")
    @MainActor
    func jsonBackupRoundTrip() throws {
        let ctx = try makeContext()
        defer { cleanup(ctx) }

        let db = try LocalDatabase(databaseURL: ctx.dbURL)
        let store = ExpenseTrackerStore(database: db, defaults: ctx.defaults)
        store.completeOnboarding(name: "Nabil", budget: 12000, enableBiometrics: false, currency: "$")
        store.addExpense(amount: 45, description: "Lunch", category: "Food", type: "EXPENSE", accountId: 1)

        let jsonData = try store.exportJSONData()
        let decoded = try #require(JSONBackupHelper.decodeBackup(from: jsonData))
        #expect(decoded.userName == "Nabil")
        #expect(decoded.currency == "$")
        #expect(decoded.expenses.first?.description == "Lunch")
    }
}
