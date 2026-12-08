import SwiftUI
import ExpenseTrackerCore

public struct AccountDetailsSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let account: Account
    public let allExpenses: [Expense]
    public let currency: String
    public let onEditAccount: () -> Void
    public let onDeleteTransaction: (Int) -> Void

    @State private var expenseToDelete: Expense?

    public init(
        account: Account,
        allExpenses: [Expense],
        currency: String,
        onEditAccount: @escaping () -> Void,
        onDeleteTransaction: @escaping (Int) -> Void
    ) {
        self.account = account
        self.allExpenses = allExpenses
        self.currency = currency
        self.onEditAccount = onEditAccount
        self.onDeleteTransaction = onDeleteTransaction
    }

    private var accountExpenses: [Expense] {
        allExpenses
            .filter { $0.accountId == account.id || ($0.type == "TRANSFER" && $0.toAccountId == account.id) }
            .sorted { $0.date > $1.date }
    }

    private var totalInflow: Double {
        accountExpenses.reduce(0.0) { acc, exp in
            if exp.type == "INCOME" && exp.accountId == account.id { return acc + exp.amount }
            if exp.type == "TRANSFER" && exp.toAccountId == account.id { return acc + exp.amount }
            return acc
        }
    }

    private var totalOutflow: Double {
        accountExpenses.reduce(0.0) { acc, exp in
            if exp.type == "EXPENSE" && exp.accountId == account.id { return acc + exp.amount }
            if exp.type == "TRANSFER" && exp.accountId == account.id { return acc + exp.amount }
            return acc
        }
    }

    public var body: some View {
        let accountColor = Color(hex: account.colorHex)
        let sub = AccountIconHelper.subtypeDisplayLabel(for: account.icon)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Main dark card
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(accountColor.opacity(0.2))
                                    .frame(width: 48, height: 48)
                                    .overlay(
                                        Image(systemName: AccountIconHelper.systemImage(for: account.icon))
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(accountColor)
                                    )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(account.name)
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundColor(palette.darkCardTextPrimary)
                                    if !sub.isEmpty {
                                        Text(sub)
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.darkCardTextSecondary)
                                    }
                                }
                            }
                            Spacer()
                            if !account.includeInBalance {
                                Text("Excluded")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(palette.cardSurface, in: Capsule())
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("CURRENT BALANCE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundColor(palette.darkCardTextSecondary)
                            Text(CurrencyFormatterHelper.format(account.balance, currency: account.currency.isEmpty ? currency : account.currency))
                                .font(.system(size: 32, weight: .black))
                                .foregroundColor(palette.darkCardTextPrimary)
                        }
                    }
                    .padding(22)
                    .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    // Inflow & Outflow Row
                    HStack(spacing: 12) {
                        inflowOutflowCard(
                            title: "Inflow",
                            amount: totalInflow,
                            icon: "arrow.down",
                            color: AppThemePalette.incomeGreen
                        )
                        inflowOutflowCard(
                            title: "Outflow",
                            amount: totalOutflow,
                            icon: "arrow.up",
                            color: AppThemePalette.expenseRed
                        )
                    }

                    Text("Account Ledger (\(accountExpenses.count))")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(palette.textPrimary)
                        .padding(.top, 4)

                    if accountExpenses.isEmpty {
                        Text("No transactions recorded for this account yet.")
                            .font(.system(size: 14))
                            .foregroundColor(palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(24)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20))
                    } else {
                        VStack(spacing: 8) {
                            ForEach(accountExpenses) { exp in
                                ExpenseItemRow(
                                    expense: exp,
                                    accounts: [account],
                                    currency: currency,
                                    onDelete: { expenseToDelete = exp }
                                )
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Account Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        dismiss()
                        onEditAccount()
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundColor(AppThemePalette.primaryAccent)
                    }
                }
            }
            .alert("Delete Transaction", isPresented: Binding(
                get: { expenseToDelete != nil },
                set: { if !$0 { expenseToDelete = nil } }
            )) {
                Button("Cancel", role: .cancel) { expenseToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let exp = expenseToDelete {
                        onDeleteTransaction(exp.id)
                    }
                    expenseToDelete = nil
                }
            } message: {
                Text("Are you sure you want to delete '\(expenseToDelete?.description ?? "")'?")
            }
        }
    }

    private func inflowOutflowCard(title: String, amount: Double, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color.opacity(0.15))
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(color)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundColor(palette.textSecondary)
                Text(CurrencyFormatterHelper.format(amount, currency: currency, decimals: 0))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(color)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
