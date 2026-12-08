import SwiftUI
import ExpenseTrackerCore

private struct InAppAlertItem: Identifiable {
    let id = UUID()
    let title: String
    let text: String
    let icon: String
    let isAccent: Bool
}

public struct NotificationsSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @ObservedObject public var store: ExpenseTrackerStore

    public init(store: ExpenseTrackerStore) {
        self.store = store
    }

    private var sections: [(String, [InAppAlertItem])] {
        let expenses = store.expenses
        let activePeriodSpent = store.activePeriodSpent
        let budgetLimit = store.budgetLimit
        let currency = store.currencySymbol

        var result: [(String, [InAppAlertItem])] = []

        // 1. Budget Alerts
        var budgetAlerts: [InAppAlertItem] = []
        let pct = budgetLimit > 0 ? Int((activePeriodSpent / budgetLimit) * 100) : 0
        if activePeriodSpent > budgetLimit {
            let over = CurrencyFormatterHelper.format(activePeriodSpent - budgetLimit, currency: currency, decimals: 0)
            budgetAlerts.append(InAppAlertItem(
                title: "Budget Exceeded",
                text: "You've overspent by \(over). Review your recent expenses.",
                icon: "exclamationmark.octagon.fill",
                isAccent: true
            ))
        } else if pct >= 80 {
            let rem = CurrencyFormatterHelper.format(budgetLimit - activePeriodSpent, currency: currency, decimals: 0)
            budgetAlerts.append(InAppAlertItem(
                title: "High Spending Alert",
                text: "\(pct)% of budget used (\(rem) remaining).",
                icon: "exclamationmark.triangle.fill",
                isAccent: true
            ))
        } else if !expenses.isEmpty {
            let rem = CurrencyFormatterHelper.format(budgetLimit - activePeriodSpent, currency: currency, decimals: 0)
            budgetAlerts.append(InAppAlertItem(
                title: "Budget On Track",
                text: "\(pct)% used — \(rem) remaining in this cycle.",
                icon: "checkmark.circle.fill",
                isAccent: false
            ))
        }
        if !budgetAlerts.isEmpty { result.append(("Budget Alerts", budgetAlerts)) }

        // 2. Spending Analysis
        var analysis: [InAppAlertItem] = []
        let expOnly = expenses.filter { $0.type == "EXPENSE" }
        if !expOnly.isEmpty {
            let groups = Dictionary(grouping: expOnly, by: \.category)
            if let top = groups.max(by: { $0.value.reduce(0) { $0 + $1.amount } < $1.value.reduce(0) { $0 + $1.amount } }) {
                let amt = top.value.reduce(0) { $0 + $1.amount }
                let topPct = activePeriodSpent > 0 ? Int((amt / activePeriodSpent) * 100) : 0
                analysis.append(InAppAlertItem(
                    title: "Top Category: \(top.key)",
                    text: "\(CurrencyFormatterHelper.format(amt, currency: currency, decimals: 0)) spent (\(topPct)% of period spend).",
                    icon: "chart.bar.fill",
                    isAccent: topPct > 50
                ))
            }
            let avg = activePeriodSpent / Double(max(1, expOnly.count))
            analysis.append(InAppAlertItem(
                title: "Avg. Transaction: \(CurrencyFormatterHelper.format(avg, currency: currency, decimals: 0))",
                text: "Across \(expOnly.count) logged expense transactions.",
                icon: "function",
                isAccent: false
            ))
        }
        if !analysis.isEmpty { result.append(("Spending Analysis", analysis)) }

        // 3. Daily Trends & Forecast
        var trends: [InAppAlertItem] = []
        let todayStart = DateMillisHelper.millis(fromDate: Calendar.current.startOfDay(for: Date()))
        let todayExp = expOnly.filter { $0.date >= todayStart }
        if !todayExp.isEmpty {
            let todaySum = todayExp.reduce(0.0) { $0 + $1.amount }
            trends.append(InAppAlertItem(
                title: "Today's Spending: \(CurrencyFormatterHelper.format(todaySum, currency: currency, decimals: 0))",
                text: "\(todayExp.count) transaction\(todayExp.count == 1 ? "" : "s") logged today.",
                icon: "calendar",
                isAccent: false
            ))
        } else {
            trends.append(InAppAlertItem(
                title: "No Spending Today",
                text: "Great discipline! Keep it going.",
                icon: "sparkles",
                isAccent: false
            ))
        }

        let proj = BudgetPeriodHelper.getPeriodProjection(
            expenses: expenses,
            budgetLimit: budgetLimit,
            periodType: store.budgetPeriodType,
            customStart: store.budgetCustomStartDate,
            customEnd: store.budgetCustomEndDate
        )
        if proj.predictedSavings >= 0 {
            trends.append(InAppAlertItem(
                title: "Savings Forecast: +\(CurrencyFormatterHelper.format(proj.predictedSavings, currency: currency, decimals: 0))",
                text: "At current pace, you'll stay under budget this cycle.",
                icon: "arrow.down.right.circle.fill",
                isAccent: false
            ))
        } else {
            trends.append(InAppAlertItem(
                title: "Over-Budget Warning",
                text: "Projected to exceed budget by \(CurrencyFormatterHelper.format(-proj.predictedSavings, currency: currency, decimals: 0)).",
                icon: "arrow.up.right.circle.fill",
                isAccent: true
            ))
        }
        result.append(("Daily Trends", trends))

        return result
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(sections, id: \.0) { sectionTitle, items in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(sectionTitle.uppercased())
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1)
                                .foregroundColor(palette.textSecondary)
                                .padding(.top, 4)

                            ForEach(items) { item in
                                HStack(alignment: .top, spacing: 12) {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(palette.background)
                                        .frame(width: 36, height: 36)
                                        .overlay(
                                            Image(systemName: item.icon)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundColor(item.isAccent ? AppThemePalette.primaryAccent : palette.textPrimary)
                                        )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(palette.textPrimary)
                                        Text(item.text)
                                            .font(.system(size: 12))
                                            .foregroundColor(palette.textSecondary)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(14)
                                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Insights & Alerts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppThemePalette.primaryAccent)
                }
            }
        }
    }
}
