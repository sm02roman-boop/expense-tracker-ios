import Foundation

public enum AnalyticsEngine {
    public static func buildSnapshot(
        expenses: [Expense],
        nowMillis: Int64 = DateMillisHelper.nowMillis(),
        calendar: Calendar = .current
    ) -> AnalyticsSnapshot {
        let expenseOnly = expenses.filter { $0.type == "EXPENSE" }
        let nowDate = DateMillisHelper.date(fromMillis: nowMillis)

        // 4 weeks calculations
        var last4Weeks: [LabeledAmount] = []
        for w in stride(from: 3, through: 0, by: -1) {
            let startDay = calendar.date(byAdding: .day, value: -(w * 7 + 6), to: nowDate) ?? nowDate
            let endDay = calendar.date(byAdding: .day, value: -(w * 7), to: nowDate) ?? nowDate
            let weekStart = DateMillisHelper.millis(fromDate: calendar.startOfDay(for: startDay))
            let weekEnd = DateMillisHelper.millis(fromDate: endOfDay(for: endDay, calendar: calendar))
            let label = "W\(4 - w)"
            let sum = expenseOnly
                .filter { $0.date >= weekStart && $0.date <= weekEnd }
                .reduce(0.0) { $0 + $1.amount }
            last4Weeks.append(LabeledAmount(label: label, amount: sum))
        }

        let total = expenseOnly.reduce(0.0) { $0 + $1.amount }

        let groupedCategories = Dictionary(grouping: expenseOnly, by: { $0.category })
        let categories = groupedCategories
            .map { LabeledAmount(label: $0.key, amount: $0.value.reduce(0.0) { $0 + $1.amount }) }
            .sorted { $0.amount > $1.amount }

        let days: Int
        if let earliest = expenseOnly.map(\.date).min() {
            let diff = nowMillis - earliest
            days = max(1, Int(diff / (1000 * 60 * 60 * 24)))
        } else {
            days = 1
        }

        let dayFormat = DateFormatter()
        dayFormat.locale = Locale(identifier: "en_US_POSIX")
        dayFormat.dateFormat = "EEE"

        var last7Days: [LabeledAmount] = []
        for i in stride(from: 6, through: 0, by: -1) {
            let targetDay = calendar.date(byAdding: .day, value: -i, to: nowDate) ?? nowDate
            let dayStartDate = calendar.startOfDay(for: targetDay)
            let dayStart = DateMillisHelper.millis(fromDate: dayStartDate)
            let dayEnd = DateMillisHelper.millis(fromDate: endOfDay(for: targetDay, calendar: calendar))
            let label = dayFormat.string(from: dayStartDate)
            let sum = expenseOnly
                .filter { $0.date >= dayStart && $0.date <= dayEnd }
                .reduce(0.0) { $0 + $1.amount }
            last7Days.append(LabeledAmount(label: label, amount: sum))
        }

        return AnalyticsSnapshot(
            last7DaysData: last7Days,
            last4WeeksData: last4Weeks,
            totalSpent: total,
            categoryData: categories,
            daysSinceFirst: days,
            dailyAvg: total / Double(days)
        )
    }

    private static func endOfDay(for date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        var comps = DateComponents()
        comps.hour = 23
        comps.minute = 59
        comps.second = 59
        comps.nanosecond = 999_000_000
        return calendar.date(byAdding: comps, to: start) ?? start
    }
}
