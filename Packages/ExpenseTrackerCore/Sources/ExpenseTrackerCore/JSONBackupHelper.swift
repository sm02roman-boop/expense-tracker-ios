import Foundation

public struct AppBackupEnvelope: Codable, Equatable, Sendable {
    public let version: String
    public let exportDate: String
    public let userName: String
    public let budgetLimit: Double
    public let budgetPeriodType: String
    public let currency: String
    public let accounts: [Account]
    public let expenses: [Expense]
    public let debtsDues: [DebtDue]
    public let plannedTransactions: [PlannedTransaction]

    public init(
        version: String = "3.0.0",
        exportDate: String = ISO8601DateFormatter().string(from: Date()),
        userName: String,
        budgetLimit: Double,
        budgetPeriodType: String,
        currency: String,
        accounts: [Account],
        expenses: [Expense],
        debtsDues: [DebtDue],
        plannedTransactions: [PlannedTransaction]
    ) {
        self.version = version
        self.exportDate = exportDate
        self.userName = userName
        self.budgetLimit = budgetLimit
        self.budgetPeriodType = budgetPeriodType
        self.currency = currency
        self.accounts = accounts
        self.expenses = expenses
        self.debtsDues = debtsDues
        self.plannedTransactions = plannedTransactions
    }
}

public enum JSONBackupHelper {
    public static func encodeBackup(_ envelope: AppBackupEnvelope) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(envelope)
    }

    public static func decodeBackup(from data: Data) -> AppBackupEnvelope? {
        let decoder = JSONDecoder()
        return try? decoder.decode(AppBackupEnvelope.self, from: data)
    }
}
