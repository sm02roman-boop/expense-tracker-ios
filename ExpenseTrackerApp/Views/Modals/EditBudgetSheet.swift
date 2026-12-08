import SwiftUI
import ExpenseTrackerCore

public struct EditBudgetSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @ObservedObject public var store: ExpenseTrackerStore

    @State private var budgetStr: String
    @State private var periodType: String
    @State private var customStart: Date
    @State private var customEnd: Date

    public init(store: ExpenseTrackerStore) {
        self.store = store
        _budgetStr = State(initialValue: String(format: "%.0f", store.budgetLimit))
        _periodType = State(initialValue: store.budgetPeriodType)
        let s = store.budgetCustomStartDate > 0
            ? DateMillisHelper.date(fromMillis: store.budgetCustomStartDate)
            : Date()
        let e = store.budgetCustomEndDate > 0
            ? DateMillisHelper.date(fromMillis: store.budgetCustomEndDate)
            : Date().addingTimeInterval(30 * 86400)
        _customStart = State(initialValue: s)
        _customEnd = State(initialValue: e)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Budget Limit (\(store.currencySymbol))")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("6000", text: $budgetStr)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Budget Cycle Period")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.textPrimary)

                        HStack(spacing: 8) {
                            ForEach([("monthly", "Monthly"), ("weekly", "Weekly"), ("custom", "Custom")], id: \.0) { key, label in
                                let selected = periodType == key
                                Button {
                                    periodType = key
                                } label: {
                                    Text(label)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(selected ? .white : palette.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(selected ? AppThemePalette.primaryAccent : palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if periodType == "custom" {
                        VStack(alignment: .leading, spacing: 12) {
                            DatePicker("Start Date", selection: $customStart, displayedComponents: .date)
                                .tint(AppThemePalette.primaryAccent)
                            DatePicker("End Date", selection: $customEnd, in: customStart..., displayedComponents: .date)
                                .tint(AppThemePalette.primaryAccent)
                        }
                        .padding(14)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        if let limit = Double(budgetStr), limit > 0 {
                            store.updateBudgetLimit(limit)
                        }
                        let startMs = periodType == "custom" ? DateMillisHelper.millis(fromDate: customStart) : 0
                        let endMs = periodType == "custom" ? DateMillisHelper.millis(fromDate: max(customStart, customEnd)) : 0
                        store.updateBudgetPeriod(periodType: periodType, customStart: startMs, customEnd: endMs)
                        dismiss()
                    } label: {
                        Text("Save Budget Settings")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Edit Budget & Cycle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
    }
}
