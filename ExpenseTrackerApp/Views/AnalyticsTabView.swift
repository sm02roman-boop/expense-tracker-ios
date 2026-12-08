import SwiftUI
import ExpenseTrackerCore

public struct AnalyticsTabView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore

    @State private var selectedStatsTab = "spending" // "spending" or "debts_dues"
    @State private var isWeekSelected = true

    private let chartColors: [Color] = [
        Color(hex: "#EA3B35"),
        Color(hex: "#8B5CF6"),
        Color(hex: "#EC4899"),
        Color(hex: "#F59E0B"),
        Color(hex: "#10B981"),
        Color(hex: "#64748B"),
        Color(hex: "#EAB308")
    ]

    public init(store: ExpenseTrackerStore) {
        self.store = store
    }

    public var body: some View {
        let snapshot = store.analyticsSnapshot
        let currency = store.currencySymbol

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(selectedStatsTab == "spending" ? "Spending Analytics" : "Liability Analytics")
                    .font(.system(size: 24, weight: .black))
                    .tracking(-0.5)
                    .foregroundColor(palette.textPrimary)

                Text(selectedStatsTab == "spending"
                     ? "Deep insights into your spending patterns."
                     : "Insights into your outstanding debts and receivables.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)

                // Segmented switch
                HStack(spacing: 4) {
                    ForEach([("spending", "Spending"), ("debts_dues", "Debts & Receivables")], id: \.0) { key, label in
                        let active = selectedStatsTab == key
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { selectedStatsTab = key }
                        } label: {
                            Text(label)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(active ? palette.textPrimary : palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(active ? palette.background : .clear, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16))

                if selectedStatsTab == "spending" {
                    spendingAnalyticsContent(snapshot: snapshot, currency: currency)
                } else {
                    liabilityAnalyticsContent(currency: currency)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 108)
        }
        .background(palette.background.ignoresSafeArea())
    }

    @ViewBuilder
    private func spendingAnalyticsContent(snapshot: AnalyticsSnapshot, currency: String) -> some View {
        let expensesOnly = store.expenses.filter { $0.type == "EXPENSE" }

        if store.expenses.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 40))
                    .foregroundColor(palette.textSecondary.opacity(0.4))
                Text("No spending data to analyze yet.")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                Text("Add transactions on the dashboard to unlock insights.")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(32)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24))
        } else {
            // Overview Card
            VStack(alignment: .leading, spacing: 18) {
                sectionHeader(icon: "chart.bar.doc.horizontal", title: "Overview")
                HStack {
                    kpiColumn(
                        value: CurrencyFormatterHelper.format(snapshot.totalSpent, currency: currency, decimals: 0),
                        label: "Total Spent",
                        color: AppThemePalette.primaryAccent
                    )
                    Rectangle().fill(palette.background).frame(width: 1, height: 44)
                    kpiColumn(
                        value: CurrencyFormatterHelper.format(snapshot.dailyAvg, currency: currency, decimals: 0),
                        label: "Daily Avg",
                        color: palette.textPrimary
                    )
                    Rectangle().fill(palette.background).frame(width: 1, height: 44)
                    kpiColumn(
                        value: "\(store.expenses.count)",
                        label: "Transactions",
                        color: palette.textPrimary
                    )
                }
            }
            .padding(20)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            // Top Category Card
            if let topCat = snapshot.categoryData.first {
                let style = CategoryStyleHelper.style(for: topCat.label, palette: palette)
                let pct = snapshot.totalSpent > 0 ? (topCat.amount / snapshot.totalSpent * 100) : 0
                VStack(alignment: .leading, spacing: 16) {
                    sectionHeader(icon: "chart.line.uptrend.xyaxis", title: "Top Spending Category")
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(palette.background)
                            .frame(width: 52, height: 52)
                            .overlay(
                                Image(systemName: style.systemImage)
                                    .font(.system(size: 22))
                                    .foregroundColor(style.tint)
                            )
                        VStack(alignment: .leading, spacing: 3) {
                            Text(topCat.label)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("\(String(format: "%.1f", pct))% of total spending")
                                .font(.system(size: 12))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        Text(CurrencyFormatterHelper.format(topCat.amount, currency: currency, decimals: 0))
                            .font(.system(size: 17, weight: .black))
                            .foregroundColor(AppThemePalette.primaryAccent)
                    }
                }
                .padding(20)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }

            // Category Breakdown
            if !snapshot.categoryData.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    sectionHeader(icon: "chart.pie.fill", title: "Category Breakdown")
                    ForEach(Array(snapshot.categoryData.prefix(6).enumerated()), id: \.element.id) { idx, item in
                        let pct = snapshot.totalSpent > 0 ? (item.amount / snapshot.totalSpent) : 0
                        let barColor = chartColors[idx % chartColors.count]
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.label)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Text("\(CurrencyFormatterHelper.format(item.amount, currency: currency, decimals: 0)) (\(String(format: "%.0f", pct * 100))%)")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                            }
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(palette.background).frame(height: 8)
                                    Capsule().fill(barColor).frame(width: max(6, g.size.width * pct), height: 8)
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
                .padding(20)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }

            // Daily Spend Trend Card
            let chartData = isWeekSelected ? snapshot.last7DaysData : snapshot.last4WeeksData
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Daily Spend Trend")
                            .font(.system(size: 19, weight: .black))
                            .foregroundColor(palette.textPrimary)
                        Text(isWeekSelected ? "Last 7 days spend activity" : "Last 4 weeks spend activity")
                            .font(.system(size: 12))
                            .foregroundColor(palette.textSecondary)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach([("Week", true), ("Month", false)], id: \.0) { label, isWeek in
                            let active = isWeekSelected == isWeek
                            Button {
                                isWeekSelected = isWeek
                            } label: {
                                Text(label)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(active ? .white : palette.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(active ? palette.darkCardSurface : .clear, in: RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(palette.background, in: RoundedRectangle(cornerRadius: 12))
                }

                SmoothLineChartView(
                    data: chartData,
                    lineColor: palette.textPrimary,
                    gridColor: palette.textSecondary.opacity(0.15),
                    dotColor: AppThemePalette.primaryAccent,
                    currency: currency
                )

                HStack {
                    ForEach(chartData) { pt in
                        Text(pt.label)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                }

                let highDay = chartData.max(by: { $0.amount < $1.amount })
                let lowDay = chartData.filter { $0.amount > 0 }.min(by: { $0.amount < $1.amount })
                HStack {
                    if let highDay {
                        Label("Peak: \(highDay.label) (\(CurrencyFormatterHelper.format(highDay.amount, currency: currency, decimals: 0)))", systemImage: "arrow.up")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(AppThemePalette.primaryAccent)
                    }
                    Spacer()
                    if let lowDay {
                        Label("Low: \(lowDay.label) (\(CurrencyFormatterHelper.format(lowDay.amount, currency: currency, decimals: 0)))", systemImage: "arrow.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                    }
                }
                .padding(12)
                .background(palette.background, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(20)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            // Period Spending Forecast Card
            forecastCard(currency: currency)

            // Spending Insights Card
            insightsCard(expensesOnly: expensesOnly, snapshot: snapshot, currency: currency)
        }
    }

    private func forecastCard(currency: String) -> some View {
        let proj = BudgetPeriodHelper.getPeriodProjection(
            expenses: store.expenses,
            budgetLimit: store.budgetLimit,
            periodType: store.budgetPeriodType,
            customStart: store.budgetCustomStartDate,
            customEnd: store.budgetCustomEndDate
        )
        let isOnTrack = proj.predictedSavings >= 0
        let totalScale = max(1.0, max(store.budgetLimit, proj.projected))
        let actualFraction = min(1.0, max(0.0, proj.spent / totalScale))
        let projFraction = min(1.0, max(0.0, proj.projected / totalScale))
        let budgetFraction = min(1.0, max(0.0, store.budgetLimit / totalScale))
        let periodTitle = store.budgetPeriodType == "weekly" ? "Weekly" : (store.budgetPeriodType == "custom" ? "Period" : "Monthly")

        return VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(palette.background)
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: isOnTrack ? "banknote.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(periodTitle) Spending Forecast")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    Text("Est. period-end spend based on daily pace")
                        .font(.system(size: 11))
                        .foregroundColor(palette.textSecondary)
                }
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Actual Spend (So Far)")
                        .font(.system(size: 11))
                        .foregroundColor(palette.textSecondary)
                    Spacer()
                    Text(CurrencyFormatterHelper.format(proj.spent, currency: currency, decimals: 0))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
                }

                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.background).frame(height: 10)
                        Capsule()
                            .fill((isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent).opacity(0.2))
                            .frame(width: g.size.width * projFraction, height: 10)
                        Capsule()
                            .fill(isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
                            .frame(width: g.size.width * actualFraction, height: 10)
                        Rectangle()
                            .fill(isOnTrack ? palette.textSecondary : AppThemePalette.primaryAccent)
                            .frame(width: 2, height: 18)
                            .offset(x: max(0, g.size.width * budgetFraction - 1))
                    }
                }
                .frame(height: 18)

                HStack {
                    Text("0")
                    Spacer()
                    Text("\(periodTitle) Budget Limit: \(CurrencyFormatterHelper.format(store.budgetLimit, currency: currency, decimals: 0))")
                        .fontWeight(.semibold)
                }
                .font(.system(size: 10))
                .foregroundColor(palette.textSecondary)
            }

            HStack {
                forecastStat(icon: "gauge.with.needle", value: "\(CurrencyFormatterHelper.format(proj.dailyRate, currency: currency, decimals: 0))/d", label: "Daily Pace", color: palette.textPrimary)
                Rectangle().fill(palette.cardSurface).frame(width: 1, height: 32)
                forecastStat(icon: "calendar", value: CurrencyFormatterHelper.format(proj.projected, currency: currency, decimals: 0), label: "Est. End", color: isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
                Rectangle().fill(palette.cardSurface).frame(width: 1, height: 32)
                forecastStat(
                    icon: isOnTrack ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                    value: "\(isOnTrack ? "+" : "-")\(CurrencyFormatterHelper.format(abs(proj.predictedSavings), currency: currency, decimals: 0))",
                    label: isOnTrack ? "Est. Savings" : "Est. Overrun",
                    color: isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent
                )
            }
            .padding(12)
            .background(palette.background, in: RoundedRectangle(cornerRadius: 16))

            HStack(spacing: 10) {
                Image(systemName: isOnTrack ? "checkmark.circle.fill" : "exclamationmark.octagon.fill")
                    .foregroundColor(isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
                Text(isOnTrack
                     ? "At this daily pace, you'll stay under budget and save \(CurrencyFormatterHelper.format(proj.predictedSavings, currency: currency, decimals: 0))."
                     : "Warning: At this pace, you'll exceed your budget by \(CurrencyFormatterHelper.format(-proj.predictedSavings, currency: currency, decimals: 0)).")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((isOnTrack ? palette.textPrimary : AppThemePalette.primaryAccent).opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        }
        .padding(20)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func insightsCard(expensesOnly: [Expense], snapshot: AnalyticsSnapshot, currency: String) -> some View {
        let biggest = expensesOnly.max(by: { $0.amount < $1.amount })
        let avgPerTxn = expensesOnly.isEmpty ? 0.0 : snapshot.totalSpent / Double(expensesOnly.count)
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "EEEE"
        let dayGroups = Dictionary(grouping: expensesOnly) { df.string(from: DateMillisHelper.date(fromMillis: $0.date)) }
        let mostActive = dayGroups.max(by: { $0.value.count < $1.value.count })

        return VStack(alignment: .leading, spacing: 14) {
            sectionHeader(icon: "lightbulb.fill", title: "Spending Insights")
            if let biggest {
                insightRow(
                    icon: "receipt",
                    label: "Biggest Expense",
                    value: CurrencyFormatterHelper.format(biggest.amount, currency: currency, decimals: 0),
                    subtitle: "\(biggest.description.isEmpty ? biggest.category : biggest.description) (\(biggest.category))",
                    accent: true
                )
            }
            if let mostActive {
                insightRow(
                    icon: "calendar",
                    label: "Most Active Day",
                    value: mostActive.key,
                    subtitle: "\(mostActive.value.count) transactions",
                    accent: false
                )
            }
            insightRow(
                icon: "divide.circle",
                label: "Average Transaction",
                value: CurrencyFormatterHelper.format(avgPerTxn, currency: currency, decimals: 0),
                subtitle: "Across \(expensesOnly.count) expenses",
                accent: false
            )
        }
        .padding(20)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    @ViewBuilder
    private func liabilityAnalyticsContent(currency: String) -> some View {
        let activeDebts = store.debtsDues.filter { !$0.isCleared && $0.type == "DEBT" }
        let activeDues = store.debtsDues.filter { !$0.isCleared && $0.type == "DUE" }
        let totalDebts = activeDebts.reduce(0.0) { $0 + $1.amount }
        let totalDues = activeDues.reduce(0.0) { $0 + $1.amount }
        let netPos = totalDues - totalDebts
        let totalSum = totalDebts + totalDues
        let debtFraction = totalSum > 0 ? totalDebts / totalSum : 0
        let dueFraction = totalSum > 0 ? totalDues / totalSum : 0

        let totalDebtsCount = store.debtsDues.filter { $0.type == "DEBT" }.count
        let settledDebtsCount = store.debtsDues.filter { $0.type == "DEBT" && $0.isCleared }.count
        let debtPct = totalDebtsCount > 0 ? Double(settledDebtsCount) / Double(totalDebtsCount) : 0

        let totalDuesCount = store.debtsDues.filter { $0.type == "DUE" }.count
        let settledDuesCount = store.debtsDues.filter { $0.type == "DUE" && $0.isCleared }.count
        let duePct = totalDuesCount > 0 ? Double(settledDuesCount) / Double(totalDuesCount) : 0

        let overdue = store.debtsDues.filter { !$0.isCleared && ($0.dueDate ?? Int64.max) < DateMillisHelper.nowMillis() }

        // Net Position Card
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(icon: "scale.3d", title: "Net Liability Position")
            HStack {
                kpiColumn(value: CurrencyFormatterHelper.format(totalDebts, currency: currency, decimals: 0), label: "You Owe", color: AppThemePalette.expenseRed)
                Rectangle().fill(palette.background).frame(width: 1, height: 42)
                kpiColumn(value: CurrencyFormatterHelper.format(totalDues, currency: currency, decimals: 0), label: "Owed to You", color: AppThemePalette.incomeGreen)
                Rectangle().fill(palette.background).frame(width: 1, height: 42)
                kpiColumn(
                    value: "\(netPos >= 0 ? "+" : "-")\(CurrencyFormatterHelper.format(abs(netPos), currency: currency, decimals: 0))",
                    label: "Net Position",
                    color: netPos >= 0 ? AppThemePalette.incomeGreen : AppThemePalette.expenseRed
                )
            }
        }
        .padding(20)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

        // Composition Bar
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(icon: "chart.pie.fill", title: "Composition")
            GeometryReader { g in
                HStack(spacing: 0) {
                    if totalSum == 0 {
                        Rectangle().fill(palette.textSecondary.opacity(0.3))
                    } else {
                        Rectangle().fill(AppThemePalette.expenseRed).frame(width: g.size.width * debtFraction)
                        Rectangle().fill(AppThemePalette.incomeGreen).frame(width: g.size.width * dueFraction)
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 14)

            HStack {
                Label("Debts: \(String(format: "%.0f", debtFraction * 100))%", systemImage: "circle.fill")
                    .foregroundColor(AppThemePalette.expenseRed)
                Spacer()
                Label("Receivables: \(String(format: "%.0f", dueFraction * 100))%", systemImage: "circle.fill")
                    .foregroundColor(AppThemePalette.incomeGreen)
            }
            .font(.system(size: 11, weight: .bold))
        }
        .padding(20)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

        // Settlement Progress
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(icon: "checkmark.circle.fill", title: "Settlement Progress")
            progressBarRow(label: "Debts Repaid", countText: "\(settledDebtsCount)/\(totalDebtsCount) cleared", pct: debtPct, color: AppThemePalette.expenseRed)
            progressBarRow(label: "Receivables Collected", countText: "\(settledDuesCount)/\(totalDuesCount) cleared", pct: duePct, color: AppThemePalette.incomeGreen)
        }
        .padding(20)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

        if !overdue.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(AppThemePalette.expenseRed)
                    Text("Overdue Actions (\(overdue.count))")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(AppThemePalette.expenseRed)
                }
                ForEach(overdue.prefix(3)) { item in
                    HStack {
                        Text(item.type == "DEBT" ? "Pay \(item.personName)" : "Collect from \(item.personName)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.textPrimary)
                        Spacer()
                        Text(CurrencyFormatterHelper.format(item.amount, currency: currency, decimals: 0))
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(palette.textPrimary)
                    }
                }
            }
            .padding(20)
            .background(AppThemePalette.expenseRed.opacity(0.1), in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppThemePalette.expenseRed.opacity(0.25), lineWidth: 1))
        }
    }

    private func sectionHeader(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 10)
                .fill(palette.background)
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(AppThemePalette.primaryAccent)
                )
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(palette.textPrimary)
        }
    }

    private func kpiColumn(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func forecastStat(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(palette.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func insightRow(icon: String, label: String, value: String, subtitle: String, accent: Bool) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(palette.background)
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: icon)
                        .foregroundColor(accent ? AppThemePalette.primaryAccent : palette.textPrimary)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(palette.textSecondary)
                Text(subtitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                    .lineLimit(1)
            }
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .black))
                .foregroundColor(accent ? AppThemePalette.primaryAccent : palette.textPrimary)
        }
    }

    private func progressBarRow(label: String, countText: String, pct: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.textSecondary)
                Spacer()
                Text("\(countText) (\(String(format: "%.0f", pct * 100))%)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(palette.textPrimary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.background).frame(height: 8)
                    Capsule().fill(color).frame(width: g.size.width * min(1, max(0, pct)), height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}
