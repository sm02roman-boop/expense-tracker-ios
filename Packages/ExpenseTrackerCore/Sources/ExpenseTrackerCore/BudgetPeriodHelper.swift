import Foundation

public enum BudgetPeriodHelper {
    public static func getPeriodRange(
        periodType: String,
        customStart: Int64,
        customEnd: Int64,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> (start: Int64, end: Int64) {
        var cal = calendar
        switch periodType {
        case "weekly":
            cal.firstWeekday = 1 // Sunday, matching Android Calendar.SUNDAY
            let startOfDay = cal.startOfDay(for: referenceDate)
            let weekday = cal.component(.weekday, from: startOfDay)
            let daysSinceSunday = weekday - 1
            let weekStart = cal.date(byAdding: .day, value: -daysSinceSunday, to: startOfDay) ?? startOfDay
            let weekEndDay = cal.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
            let weekEnd = endOfDay(for: weekEndDay, calendar: cal)
            return (DateMillisHelper.millis(fromDate: weekStart), DateMillisHelper.millis(fromDate: weekEnd))

        case "custom":
            if customStart == 0 || customEnd == 0 {
                return monthRange(for: referenceDate, calendar: cal)
            }
            let startDate = cal.startOfDay(for: DateMillisHelper.date(fromMillis: customStart))
            let endDate = endOfDay(for: DateMillisHelper.date(fromMillis: customEnd), calendar: cal)
            return (DateMillisHelper.millis(fromDate: startDate), DateMillisHelper.millis(fromDate: endDate))

        default: // "monthly"
            return monthRange(for: referenceDate, calendar: cal)
        }
    }

    public static func getPeriodProjection(
        expenses: [Expense],
        budgetLimit: Double,
        periodType: String,
        customStart: Int64,
        customEnd: Int64,
        nowMillis: Int64 = DateMillisHelper.nowMillis(),
        calendar: Calendar = .current
    ) -> PeriodProjection {
        let referenceDate = DateMillisHelper.date(fromMillis: nowMillis)
        let range = getPeriodRange(
            periodType: periodType,
            customStart: customStart,
            customEnd: customEnd,
            referenceDate: referenceDate,
            calendar: calendar
        )
        let start = range.start
        let end = range.end

        let spent = expenses
            .filter { $0.type == "EXPENSE" && $0.date >= start && $0.date <= end }
            .reduce(0.0) { $0 + $1.amount }

        let startDay = calendar.startOfDay(for: DateMillisHelper.date(fromMillis: start))
        let endDay = calendar.startOfDay(for: DateMillisHelper.date(fromMillis: end))
        let daysTotal = max(1, (calendar.dateComponents([.day], from: startDay, to: endDay).day ?? 0) + 1)

        let daysElapsed: Int
        if nowMillis < start {
            daysElapsed = 1
        } else if nowMillis > end {
            daysElapsed = daysTotal
        } else {
            let nowDay = calendar.startOfDay(for: referenceDate)
            let elapsed = (calendar.dateComponents([.day], from: startDay, to: nowDay).day ?? 0) + 1
            daysElapsed = min(daysTotal, max(1, elapsed))
        }

        let dailyRate = daysElapsed > 0 ? spent / Double(daysElapsed) : 0.0
        let projected = dailyRate * Double(daysTotal)
        let predictedSavings = budgetLimit - projected

        return PeriodProjection(
            spent: spent,
            projected: projected,
            predictedSavings: predictedSavings,
            dailyRate: dailyRate,
            daysTotal: daysTotal,
            daysElapsed: daysElapsed
        )
    }

    private static func monthRange(for date: Date, calendar: Calendar) -> (start: Int64, end: Int64) {
        let comps = calendar.dateComponents([.year, .month], from: date)
        let monthStart = calendar.date(from: comps) ?? calendar.startOfDay(for: date)
        let dayRange = calendar.range(of: .day, in: .month, for: monthStart)
        let lastDayOffset = (dayRange?.count ?? 30) - 1
        let lastDay = calendar.date(byAdding: .day, value: lastDayOffset, to: monthStart) ?? monthStart
        let monthEnd = endOfDay(for: lastDay, calendar: calendar)
        return (DateMillisHelper.millis(fromDate: monthStart), DateMillisHelper.millis(fromDate: monthEnd))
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
