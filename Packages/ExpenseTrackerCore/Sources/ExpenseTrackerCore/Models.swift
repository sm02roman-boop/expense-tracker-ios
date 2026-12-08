import Foundation

public struct Account: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: Int
    public var name: String
    public var balance: Double
    public var colorHex: String
    public var icon: String // "wallet", "bank", "mobile_bkash", "card_visa", "savings_fd"
    public var currency: String
    public var includeInBalance: Bool
    public var displayOrder: Int

    public init(
        id: Int = 0,
        name: String,
        balance: Double,
        colorHex: String = "#EA3B35",
        icon: String = "wallet",
        currency: String = "৳",
        includeInBalance: Bool = true,
        displayOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.balance = balance
        self.colorHex = colorHex
        self.icon = icon
        self.currency = currency
        self.includeInBalance = includeInBalance
        self.displayOrder = displayOrder
    }
}

public struct Expense: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: Int
    public var amount: Double
    public var description: String
    public var category: String
    public var date: Int64 // Epoch milliseconds
    public var type: String // "EXPENSE", "INCOME", "TRANSFER"
    public var accountId: Int?
    public var toAccountId: Int?
    public var tags: String

    public init(
        id: Int = 0,
        amount: Double,
        description: String,
        category: String,
        date: Int64,
        type: String = "EXPENSE",
        accountId: Int? = nil,
        toAccountId: Int? = nil,
        tags: String = ""
    ) {
        self.id = id
        self.amount = amount
        self.description = description
        self.category = category
        self.date = date
        self.type = type
        self.accountId = accountId
        self.toAccountId = toAccountId
        self.tags = tags
    }

    public var tagsList: [String] {
        tags.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

public struct DebtDue: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: Int
    public var personName: String
    public var amount: Double
    public var description: String
    public var date: Int64 // Epoch milliseconds
    public var dueDate: Int64? // Epoch milliseconds
    public var type: String // "DEBT" (owed to others) or "DUE" (owed to me)
    public var isCleared: Bool
    public var accountId: Int?

    public init(
        id: Int = 0,
        personName: String,
        amount: Double,
        description: String,
        date: Int64,
        dueDate: Int64? = nil,
        type: String,
        isCleared: Bool = false,
        accountId: Int? = nil
    ) {
        self.id = id
        self.personName = personName
        self.amount = amount
        self.description = description
        self.date = date
        self.dueDate = dueDate
        self.type = type
        self.isCleared = isCleared
        self.accountId = accountId
    }
}

public struct PlannedTransaction: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: Int
    public var title: String
    public var amount: Double
    public var category: String
    public var type: String // "EXPENSE", "INCOME"
    public var accountId: Int
    public var startDate: Int64 // Epoch milliseconds
    public var intervalType: String // "DAY", "WEEK", "MONTH", "YEAR"
    public var intervalN: Int
    public var oneTime: Bool
    public var nextDueDate: Int64 // Epoch milliseconds
    public var isActive: Bool
    public var description: String

    public init(
        id: Int = 0,
        title: String,
        amount: Double,
        category: String,
        type: String,
        accountId: Int,
        startDate: Int64,
        intervalType: String,
        intervalN: Int,
        oneTime: Bool,
        nextDueDate: Int64,
        isActive: Bool = true,
        description: String = ""
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.category = category
        self.type = type
        self.accountId = accountId
        self.startDate = startDate
        self.intervalType = intervalType
        self.intervalN = intervalN
        self.oneTime = oneTime
        self.nextDueDate = nextDueDate
        self.isActive = isActive
        self.description = description
    }
}

public struct PeriodProjection: Equatable, Sendable {
    public let spent: Double
    public let projected: Double
    public let predictedSavings: Double
    public let dailyRate: Double
    public let daysTotal: Int
    public let daysElapsed: Int

    public init(
        spent: Double,
        projected: Double,
        predictedSavings: Double,
        dailyRate: Double,
        daysTotal: Int,
        daysElapsed: Int
    ) {
        self.spent = spent
        self.projected = projected
        self.predictedSavings = predictedSavings
        self.dailyRate = dailyRate
        self.daysTotal = daysTotal
        self.daysElapsed = daysElapsed
    }
}

public struct LabeledAmount: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let amount: Double

    public init(label: String, amount: Double) {
        self.id = label
        self.label = label
        self.amount = amount
    }
}

public struct AnalyticsSnapshot: Equatable, Sendable {
    public let last7DaysData: [LabeledAmount]
    public let last4WeeksData: [LabeledAmount]
    public let totalSpent: Double
    public let categoryData: [LabeledAmount]
    public let daysSinceFirst: Int
    public let dailyAvg: Double

    public init(
        last7DaysData: [LabeledAmount],
        last4WeeksData: [LabeledAmount],
        totalSpent: Double,
        categoryData: [LabeledAmount],
        daysSinceFirst: Int,
        dailyAvg: Double
    ) {
        self.last7DaysData = last7DaysData
        self.last4WeeksData = last4WeeksData
        self.totalSpent = totalSpent
        self.categoryData = categoryData
        self.daysSinceFirst = daysSinceFirst
        self.dailyAvg = dailyAvg
    }
}

public struct CurrencyFormatterHelper {
    public static let supportedCurrencies: [(symbol: String, name: String)] = [
        ("৳", "BDT (৳)"),
        ("$", "USD ($)"),
        ("€", "EUR (€)"),
        ("£", "GBP (£)"),
        ("₹", "INR (₹)"),
        ("¥", "JPY (¥)"),
        ("CA$", "CAD (CA$)"),
        ("A$", "AUD (A$)")
    ]

    public static func format(_ amount: Double, currency: String = "৳", decimals: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals
        let formatted = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.\(decimals)f", amount)
        return "\(currency)\(formatted)"
    }
}

public enum DateMillisHelper {
    public static func nowMillis() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000.0)
    }

    public static func date(fromMillis millis: Int64) -> Date {
        Date(timeIntervalSince1970: Double(millis) / 1000.0)
    }

    public static func millis(fromDate date: Date) -> Int64 {
        Int64(date.timeIntervalSince1970 * 1000.0)
    }
}
