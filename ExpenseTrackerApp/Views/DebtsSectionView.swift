import SwiftUI
import ExpenseTrackerCore

public struct DebtsSectionView: View {
    @Environment(\.appPalette) private var palette
    public let type: String // "DEBT" or "DUE"
    public let debtsDues: [DebtDue]
    public let accounts: [Account]
    public let currency: String
    public let onSettle: (_ item: DebtDue, _ paidAmount: Double, _ logAsTransaction: Bool, _ accountId: Int) -> Void
    public let onDelete: (Int) -> Void

    @State private var searchQuery = ""
    @State private var statusFilter = "pending" // "pending", "settled", "all"
    @State private var itemToSettle: DebtDue?
    @State private var itemToDelete: DebtDue?

    private static let dateFmt: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "dd MMM, yyyy"
        return df
    }()

    public init(
        type: String,
        debtsDues: [DebtDue],
        accounts: [Account],
        currency: String,
        onSettle: @escaping (_ item: DebtDue, _ paidAmount: Double, _ logAsTransaction: Bool, _ accountId: Int) -> Void,
        onDelete: @escaping (Int) -> Void
    ) {
        self.type = type
        self.debtsDues = debtsDues
        self.accounts = accounts
        self.currency = currency
        self.onSettle = onSettle
        self.onDelete = onDelete
    }

    private var filteredList: [DebtDue] {
        debtsDues.filter { item in
            let matchesType = item.type == type
            let matchesSearch = searchQuery.isEmpty
                || item.personName.localizedCaseInsensitiveContains(searchQuery)
                || item.description.localizedCaseInsensitiveContains(searchQuery)
            let matchesStatus: Bool
            switch statusFilter {
            case "pending": matchesStatus = !item.isCleared
            case "settled": matchesStatus = item.isCleared
            default: matchesStatus = true
            }
            return matchesType && matchesSearch && matchesStatus
        }
    }

    private var activeTotal: Double {
        debtsDues.filter { $0.type == type && !$0.isCleared }.reduce(0.0) { $0 + $1.amount }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Summary Banner Card
            VStack(alignment: .leading, spacing: 6) {
                Text(type == "DEBT" ? "Total Owed (Pending)" : "Total Collectible (Pending)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.darkCardTextSecondary)
                Text(CurrencyFormatterHelper.format(activeTotal, currency: currency))
                    .font(.system(size: 24, weight: .black))
                    .foregroundColor(palette.darkCardTextPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            // Search Bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(palette.textSecondary)
                TextField("Search by name or note...", text: $searchQuery)
                    .foregroundColor(palette.textPrimary)
            }
            .padding(12)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 14))

            // Filter Chips
            HStack(spacing: 8) {
                ForEach([("pending", "Active / Pending"), ("settled", "Cleared / Settled"), ("all", "All Logs")], id: \.0) { key, label in
                    let selected = statusFilter == key
                    Button {
                        statusFilter = key
                    } label: {
                        Text(label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(selected ? .white : palette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selected ? AppThemePalette.primaryAccent : palette.cardSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if filteredList.isEmpty {
                Text("No records found.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20))
            } else {
                VStack(spacing: 10) {
                    ForEach(filteredList) { item in
                        debtItemRow(item)
                    }
                }
            }
        }
        .sheet(item: $itemToSettle) { target in
            SettleDebtSheet(
                item: target,
                accounts: accounts,
                currency: currency,
                onConfirm: { paid, logTx, accId in
                    onSettle(target, paid, logTx, accId)
                }
            )
            .environment(\.appPalette, palette)
        }
        .alert("Delete Record", isPresented: Binding(
            get: { itemToDelete != nil },
            set: { if !$0 { itemToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { itemToDelete = nil }
            Button("Delete", role: .destructive) {
                if let target = itemToDelete {
                    onDelete(target.id)
                }
                itemToDelete = nil
            }
        } message: {
            Text("Delete record with '\(itemToDelete?.personName ?? "")'?")
        }
    }

    private func debtItemRow(_ item: DebtDue) -> some View {
        let isDebt = item.type == "DEBT"
        let accentColor = isDebt ? AppThemePalette.expenseRed : AppThemePalette.incomeGreen
        let initial = item.personName.first.map { String($0).uppercased() } ?? "?"
        let isOverdue = !item.isCleared && (item.dueDate ?? Int64.max) < DateMillisHelper.nowMillis()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(accentColor.opacity(0.15))
                    .frame(width: 42, height: 42)
                    .overlay(
                        Text(initial)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(accentColor)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(item.personName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                        if item.isCleared {
                            Text("Settled")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(AppThemePalette.incomeGreen)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppThemePalette.incomeGreen.opacity(0.15), in: Capsule())
                        } else if isOverdue {
                            Text("Overdue")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(AppThemePalette.expenseRed)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppThemePalette.expenseRed.opacity(0.15), in: Capsule())
                        }
                    }
                    Text(item.description)
                        .font(.system(size: 12))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                    if let due = item.dueDate {
                        Text("Due \(Self.dateFmt.string(from: DateMillisHelper.date(fromMillis: due)))")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(isOverdue ? AppThemePalette.expenseRed : palette.textSecondary)
                    }
                }

                Spacer()

                Text(CurrencyFormatterHelper.format(item.amount, currency: currency))
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(item.isCleared ? palette.textSecondary : accentColor)
            }

            HStack {
                Text(Self.dateFmt.string(from: DateMillisHelper.date(fromMillis: item.date)))
                    .font(.system(size: 10))
                    .foregroundColor(palette.textSecondary)
                Spacer()
                if !item.isCleared {
                    Button {
                        itemToSettle = item
                    } label: {
                        Text(isDebt ? "Repay / Settle" : "Collect / Settle")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    itemToDelete = item
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundColor(AppThemePalette.primaryAccent)
                        .padding(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct SettleDebtSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let item: DebtDue
    let accounts: [Account]
    let currency: String
    let onConfirm: (_ paidAmount: Double, _ logAsTransaction: Bool, _ accountId: Int) -> Void

    @State private var paymentTab = "full"
    @State private var settleAmountStr = ""
    @State private var logAsTransaction = true
    @State private var selectedAccountId: Int

    init(item: DebtDue, accounts: [Account], currency: String, onConfirm: @escaping (Double, Bool, Int) -> Void) {
        self.item = item
        self.accounts = accounts
        self.currency = currency
        self.onConfirm = onConfirm
        _selectedAccountId = State(initialValue: accounts.first?.id ?? 1)
    }

    private var parsedAmount: Double {
        paymentTab == "full" ? item.amount : (Double(settleAmountStr) ?? 0.0)
    }

    var body: some View {
        let isDebt = item.type == "DEBT"
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Person summary card
                    HStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppThemePalette.primaryAccent.opacity(0.15))
                            .frame(width: 44, height: 44)
                            .overlay(
                                Text(item.personName.first.map { String($0).uppercased() } ?? "?")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(AppThemePalette.primaryAccent)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.personName)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text(isDebt ? "You owe them" : "They owe you")
                                .font(.system(size: 11))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(CurrencyFormatterHelper.format(item.amount, currency: currency))
                                .font(.system(size: 16, weight: .black))
                                .foregroundColor(isDebt ? AppThemePalette.expenseRed : AppThemePalette.incomeGreen)
                            Text(isDebt ? "Total Owed" : "Total Due")
                                .font(.system(size: 10))
                                .foregroundColor(palette.textSecondary)
                        }
                    }
                    .padding(14)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16))

                    // Full vs Partial Toggle
                    HStack(spacing: 6) {
                        ForEach([("full", "Full Settle"), ("partial", "Partial Pay")], id: \.0) { key, label in
                            let selected = paymentTab == key
                            Button {
                                paymentTab = key
                            } label: {
                                Text(label)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(selected ? AppThemePalette.primaryAccent : .clear, in: RoundedRectangle(cornerRadius: 9))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    if paymentTab == "partial" {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Settlement Amount (\(currency))")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            TextField("0.00", text: $settleAmountStr)
                                .keyboardType(.decimalPad)
                                .foregroundColor(palette.textPrimary)
                                .padding(14)
                                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        }
                    } else {
                        VStack(spacing: 4) {
                            Text("SETTLEMENT AMOUNT")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundColor(palette.textSecondary)
                            Text(CurrencyFormatterHelper.format(item.amount, currency: currency))
                                .font(.system(size: 26, weight: .black))
                                .foregroundColor(palette.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(18)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 14))
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Log as Transaction?")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text(isDebt ? "Deduct from selected account" : "Credit to selected account")
                                .font(.system(size: 11))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: $logAsTransaction)
                            .labelsHidden()
                            .tint(AppThemePalette.primaryAccent)
                    }
                    .padding(14)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    if logAsTransaction && !accounts.isEmpty {
                        Menu {
                            ForEach(accounts) { acc in
                                Button(acc.name) { selectedAccountId = acc.id }
                            }
                        } label: {
                            HStack {
                                Text("Account: \(accounts.first(where: { $0.id == selectedAccountId })?.name ?? "Cash")")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(palette.textSecondary)
                            }
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    Button {
                        guard parsedAmount > 0 else { return }
                        onConfirm(parsedAmount, logAsTransaction, selectedAccountId)
                        dismiss()
                    } label: {
                        Text("Confirm Settlement")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(parsedAmount > 0 ? AppThemePalette.primaryAccent : palette.textSecondary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(parsedAmount <= 0)
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(isDebt ? "Settle Debt" : "Settle Receivable")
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
