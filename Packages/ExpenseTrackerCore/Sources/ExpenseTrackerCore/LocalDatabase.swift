import Foundation
import SQLite3

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

public final class LocalDatabase {
    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "com.neosparkx.expensetracker.db", qos: .userInitiated)

    public init(databaseURL: URL) throws {
        let dir = databaseURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        var handle: OpaquePointer?
        let rc = sqlite3_open_v2(
            databaseURL.path,
            &handle,
            SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
            nil
        )
        guard rc == SQLITE_OK, let opened = handle else {
            let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error"
            sqlite3_close(handle)
            throw NSError(domain: "LocalDatabase", code: Int(rc), userInfo: [NSLocalizedDescriptionKey: msg])
        }
        self.db = opened
        try createSchema()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private func createSchema() throws {
        let sql = """
        PRAGMA foreign_keys = ON;
        CREATE TABLE IF NOT EXISTS accounts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            balance REAL NOT NULL DEFAULT 0.0,
            colorHex TEXT NOT NULL DEFAULT '#EA3B35',
            icon TEXT NOT NULL DEFAULT 'wallet',
            currency TEXT NOT NULL DEFAULT '৳',
            includeInBalance INTEGER NOT NULL DEFAULT 1,
            displayOrder INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            description TEXT NOT NULL,
            category TEXT NOT NULL,
            date INTEGER NOT NULL,
            type TEXT NOT NULL DEFAULT 'EXPENSE',
            accountId INTEGER,
            toAccountId INTEGER,
            tags TEXT NOT NULL DEFAULT ''
        );
        CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date);
        CREATE INDEX IF NOT EXISTS idx_expenses_accountId ON expenses(accountId);
        CREATE TABLE IF NOT EXISTS debts_dues (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            personName TEXT NOT NULL,
            amount REAL NOT NULL,
            description TEXT NOT NULL,
            date INTEGER NOT NULL,
            dueDate INTEGER,
            type TEXT NOT NULL,
            isCleared INTEGER NOT NULL DEFAULT 0,
            accountId INTEGER
        );
        CREATE TABLE IF NOT EXISTS planned_transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            type TEXT NOT NULL,
            accountId INTEGER NOT NULL,
            startDate INTEGER NOT NULL,
            intervalType TEXT NOT NULL,
            intervalN INTEGER NOT NULL,
            oneTime INTEGER NOT NULL DEFAULT 0,
            nextDueDate INTEGER NOT NULL,
            isActive INTEGER NOT NULL DEFAULT 1,
            description TEXT NOT NULL DEFAULT ''
        );
        """
        try execute(sql)
    }

    private func execute(_ sql: String) throws {
        try queue.sync {
            var errMsg: UnsafeMutablePointer<CChar>?
            let rc = sqlite3_exec(db, sql, nil, nil, &errMsg)
            if rc != SQLITE_OK {
                let message = errMsg.map { String(cString: $0) } ?? "SQLite exec error"
                sqlite3_free(errMsg)
                throw NSError(domain: "LocalDatabase", code: Int(rc), userInfo: [NSLocalizedDescriptionKey: message])
            }
        }
    }

    // MARK: - Accounts

    public func fetchAccounts() -> [Account] {
        queue.sync {
            var result: [Account] = []
            var stmt: OpaquePointer?
            let sql = "SELECT id, name, balance, colorHex, icon, currency, includeInBalance, displayOrder FROM accounts ORDER BY displayOrder ASC, id ASC"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(Account(
                    id: Int(sqlite3_column_int(stmt, 0)),
                    name: stringCol(stmt, 1),
                    balance: sqlite3_column_double(stmt, 2),
                    colorHex: stringCol(stmt, 3),
                    icon: stringCol(stmt, 4),
                    currency: stringCol(stmt, 5),
                    includeInBalance: sqlite3_column_int(stmt, 6) != 0,
                    displayOrder: Int(sqlite3_column_int(stmt, 7))
                ))
            }
            return result
        }
    }

    public func fetchAccount(id: Int) -> Account? {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "SELECT id, name, balance, colorHex, icon, currency, includeInBalance, displayOrder FROM accounts WHERE id = ? LIMIT 1"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(id))
            guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
            return Account(
                id: Int(sqlite3_column_int(stmt, 0)),
                name: stringCol(stmt, 1),
                balance: sqlite3_column_double(stmt, 2),
                colorHex: stringCol(stmt, 3),
                icon: stringCol(stmt, 4),
                currency: stringCol(stmt, 5),
                includeInBalance: sqlite3_column_int(stmt, 6) != 0,
                displayOrder: Int(sqlite3_column_int(stmt, 7))
            )
        }
    }

    @discardableResult
    public func insertAccount(_ account: Account) -> Int {
        queue.sync {
            var stmt: OpaquePointer?
            let hasExplicitId = account.id > 0
            let sql = hasExplicitId
                ? "INSERT INTO accounts (id, name, balance, colorHex, icon, currency, includeInBalance, displayOrder) VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
                : "INSERT INTO accounts (name, balance, colorHex, icon, currency, includeInBalance, displayOrder) VALUES (?, ?, ?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            defer { sqlite3_finalize(stmt) }

            var idx: Int32 = 1
            if hasExplicitId {
                sqlite3_bind_int(stmt, idx, Int32(account.id))
                idx += 1
            }
            bindText(stmt, idx, account.name); idx += 1
            sqlite3_bind_double(stmt, idx, account.balance); idx += 1
            bindText(stmt, idx, account.colorHex); idx += 1
            bindText(stmt, idx, account.icon); idx += 1
            bindText(stmt, idx, account.currency); idx += 1
            sqlite3_bind_int(stmt, idx, account.includeInBalance ? 1 : 0); idx += 1
            sqlite3_bind_int(stmt, idx, Int32(account.displayOrder))

            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return hasExplicitId ? account.id : Int(sqlite3_last_insert_rowid(db))
        }
    }

    public func updateAccount(_ account: Account) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "UPDATE accounts SET name = ?, balance = ?, colorHex = ?, icon = ?, currency = ?, includeInBalance = ?, displayOrder = ? WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            bindText(stmt, 1, account.name)
            sqlite3_bind_double(stmt, 2, account.balance)
            bindText(stmt, 3, account.colorHex)
            bindText(stmt, 4, account.icon)
            bindText(stmt, 5, account.currency)
            sqlite3_bind_int(stmt, 6, account.includeInBalance ? 1 : 0)
            sqlite3_bind_int(stmt, 7, Int32(account.displayOrder))
            sqlite3_bind_int(stmt, 8, Int32(account.id))
            sqlite3_step(stmt)
        }
    }

    public func deleteAccount(id: Int) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "DELETE FROM accounts WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(id))
            sqlite3_step(stmt)
        }
    }

    public func reassignExpenseAccount(from oldAccountId: Int, to newAccountId: Int) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "UPDATE expenses SET accountId = ? WHERE accountId = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(newAccountId))
            sqlite3_bind_int(stmt, 2, Int32(oldAccountId))
            sqlite3_step(stmt)
        }
    }

    // MARK: - Expenses

    public func fetchExpenses() -> [Expense] {
        queue.sync {
            var result: [Expense] = []
            var stmt: OpaquePointer?
            let sql = "SELECT id, amount, description, category, date, type, accountId, toAccountId, tags FROM expenses ORDER BY date DESC, id DESC"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(Expense(
                    id: Int(sqlite3_column_int(stmt, 0)),
                    amount: sqlite3_column_double(stmt, 1),
                    description: stringCol(stmt, 2),
                    category: stringCol(stmt, 3),
                    date: sqlite3_column_int64(stmt, 4),
                    type: stringCol(stmt, 5),
                    accountId: optionalIntCol(stmt, 6),
                    toAccountId: optionalIntCol(stmt, 7),
                    tags: stringCol(stmt, 8)
                ))
            }
            return result
        }
    }

    @discardableResult
    public func insertExpense(_ expense: Expense) -> Int {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "INSERT INTO expenses (amount, description, category, date, type, accountId, toAccountId, tags) VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_double(stmt, 1, expense.amount)
            bindText(stmt, 2, expense.description)
            bindText(stmt, 3, expense.category)
            sqlite3_bind_int64(stmt, 4, expense.date)
            bindText(stmt, 5, expense.type)
            bindOptionalInt(stmt, 6, expense.accountId)
            bindOptionalInt(stmt, 7, expense.toAccountId)
            bindText(stmt, 8, expense.tags)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_last_insert_rowid(db))
        }
    }

    public func deleteExpense(id: Int) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "DELETE FROM expenses WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(id))
            sqlite3_step(stmt)
        }
    }

    // MARK: - Debts & Dues

    public func fetchDebtsDues() -> [DebtDue] {
        queue.sync {
            var result: [DebtDue] = []
            var stmt: OpaquePointer?
            let sql = "SELECT id, personName, amount, description, date, dueDate, type, isCleared, accountId FROM debts_dues ORDER BY isCleared ASC, date DESC, id DESC"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(DebtDue(
                    id: Int(sqlite3_column_int(stmt, 0)),
                    personName: stringCol(stmt, 1),
                    amount: sqlite3_column_double(stmt, 2),
                    description: stringCol(stmt, 3),
                    date: sqlite3_column_int64(stmt, 4),
                    dueDate: optionalInt64Col(stmt, 5),
                    type: stringCol(stmt, 6),
                    isCleared: sqlite3_column_int(stmt, 7) != 0,
                    accountId: optionalIntCol(stmt, 8)
                ))
            }
            return result
        }
    }

    @discardableResult
    public func insertDebtDue(_ item: DebtDue) -> Int {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "INSERT INTO debts_dues (personName, amount, description, date, dueDate, type, isCleared, accountId) VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            defer { sqlite3_finalize(stmt) }
            bindText(stmt, 1, item.personName)
            sqlite3_bind_double(stmt, 2, item.amount)
            bindText(stmt, 3, item.description)
            sqlite3_bind_int64(stmt, 4, item.date)
            bindOptionalInt64(stmt, 5, item.dueDate)
            bindText(stmt, 6, item.type)
            sqlite3_bind_int(stmt, 7, item.isCleared ? 1 : 0)
            bindOptionalInt(stmt, 8, item.accountId)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_last_insert_rowid(db))
        }
    }

    public func updateDebtDue(_ item: DebtDue) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "UPDATE debts_dues SET personName = ?, amount = ?, description = ?, date = ?, dueDate = ?, type = ?, isCleared = ?, accountId = ? WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            bindText(stmt, 1, item.personName)
            sqlite3_bind_double(stmt, 2, item.amount)
            bindText(stmt, 3, item.description)
            sqlite3_bind_int64(stmt, 4, item.date)
            bindOptionalInt64(stmt, 5, item.dueDate)
            bindText(stmt, 6, item.type)
            sqlite3_bind_int(stmt, 7, item.isCleared ? 1 : 0)
            bindOptionalInt(stmt, 8, item.accountId)
            sqlite3_bind_int(stmt, 9, Int32(item.id))
            sqlite3_step(stmt)
        }
    }

    public func deleteDebtDue(id: Int) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "DELETE FROM debts_dues WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(id))
            sqlite3_step(stmt)
        }
    }

    // MARK: - Planned Transactions

    public func fetchPlannedTransactions() -> [PlannedTransaction] {
        queue.sync {
            var result: [PlannedTransaction] = []
            var stmt: OpaquePointer?
            let sql = "SELECT id, title, amount, category, type, accountId, startDate, intervalType, intervalN, oneTime, nextDueDate, isActive, description FROM planned_transactions ORDER BY isActive DESC, nextDueDate ASC, id ASC"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(PlannedTransaction(
                    id: Int(sqlite3_column_int(stmt, 0)),
                    title: stringCol(stmt, 1),
                    amount: sqlite3_column_double(stmt, 2),
                    category: stringCol(stmt, 3),
                    type: stringCol(stmt, 4),
                    accountId: Int(sqlite3_column_int(stmt, 5)),
                    startDate: sqlite3_column_int64(stmt, 6),
                    intervalType: stringCol(stmt, 7),
                    intervalN: Int(sqlite3_column_int(stmt, 8)),
                    oneTime: sqlite3_column_int(stmt, 9) != 0,
                    nextDueDate: sqlite3_column_int64(stmt, 10),
                    isActive: sqlite3_column_int(stmt, 11) != 0,
                    description: stringCol(stmt, 12)
                ))
            }
            return result
        }
    }

    @discardableResult
    public func insertPlannedTransaction(_ item: PlannedTransaction) -> Int {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "INSERT INTO planned_transactions (title, amount, category, type, accountId, startDate, intervalType, intervalN, oneTime, nextDueDate, isActive, description) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            defer { sqlite3_finalize(stmt) }
            bindText(stmt, 1, item.title)
            sqlite3_bind_double(stmt, 2, item.amount)
            bindText(stmt, 3, item.category)
            bindText(stmt, 4, item.type)
            sqlite3_bind_int(stmt, 5, Int32(item.accountId))
            sqlite3_bind_int64(stmt, 6, item.startDate)
            bindText(stmt, 7, item.intervalType)
            sqlite3_bind_int(stmt, 8, Int32(item.intervalN))
            sqlite3_bind_int(stmt, 9, item.oneTime ? 1 : 0)
            sqlite3_bind_int64(stmt, 10, item.nextDueDate)
            sqlite3_bind_int(stmt, 11, item.isActive ? 1 : 0)
            bindText(stmt, 12, item.description)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_last_insert_rowid(db))
        }
    }

    public func updatePlannedTransaction(_ item: PlannedTransaction) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "UPDATE planned_transactions SET title = ?, amount = ?, category = ?, type = ?, accountId = ?, startDate = ?, intervalType = ?, intervalN = ?, oneTime = ?, nextDueDate = ?, isActive = ?, description = ? WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            bindText(stmt, 1, item.title)
            sqlite3_bind_double(stmt, 2, item.amount)
            bindText(stmt, 3, item.category)
            bindText(stmt, 4, item.type)
            sqlite3_bind_int(stmt, 5, Int32(item.accountId))
            sqlite3_bind_int64(stmt, 6, item.startDate)
            bindText(stmt, 7, item.intervalType)
            sqlite3_bind_int(stmt, 8, Int32(item.intervalN))
            sqlite3_bind_int(stmt, 9, item.oneTime ? 1 : 0)
            sqlite3_bind_int64(stmt, 10, item.nextDueDate)
            sqlite3_bind_int(stmt, 11, item.isActive ? 1 : 0)
            bindText(stmt, 12, item.description)
            sqlite3_bind_int(stmt, 13, Int32(item.id))
            sqlite3_step(stmt)
        }
    }

    public func deletePlannedTransaction(id: Int) {
        queue.sync {
            var stmt: OpaquePointer?
            let sql = "DELETE FROM planned_transactions WHERE id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(id))
            sqlite3_step(stmt)
        }
    }

    public func clearAllTables() throws {
        try execute("""
            DELETE FROM expenses;
            DELETE FROM debts_dues;
            DELETE FROM planned_transactions;
            DELETE FROM accounts;
            DELETE FROM sqlite_sequence;
        """)
    }

    // MARK: - Helpers

    private func stringCol(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let cStr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: cStr)
    }

    private func optionalIntCol(_ stmt: OpaquePointer?, _ index: Int32) -> Int? {
        if sqlite3_column_type(stmt, index) == SQLITE_NULL { return nil }
        return Int(sqlite3_column_int(stmt, index))
    }

    private func optionalInt64Col(_ stmt: OpaquePointer?, _ index: Int32) -> Int64? {
        if sqlite3_column_type(stmt, index) == SQLITE_NULL { return nil }
        return sqlite3_column_int64(stmt, index)
    }

    private func bindText(_ stmt: OpaquePointer?, _ index: Int32, _ value: String) {
        sqlite3_bind_text(stmt, index, value, -1, SQLITE_TRANSIENT)
    }

    private func bindOptionalInt(_ stmt: OpaquePointer?, _ index: Int32, _ value: Int?) {
        if let value {
            sqlite3_bind_int(stmt, index, Int32(value))
        } else {
            sqlite3_bind_null(stmt, index)
        }
    }

    private func bindOptionalInt64(_ stmt: OpaquePointer?, _ index: Int32, _ value: Int64?) {
        if let value {
            sqlite3_bind_int64(stmt, index, value)
        } else {
            sqlite3_bind_null(stmt, index)
        }
    }
}
