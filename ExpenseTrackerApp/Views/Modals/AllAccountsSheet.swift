import SwiftUI
import ExpenseTrackerCore

public struct AllAccountsSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let accounts: [Account]
    public let hideBalance: Bool
    public let currency: String
    public let onAccountClick: (Account) -> Void
    public let onAddAccountClick: () -> Void

    public init(
        accounts: [Account],
        hideBalance: Bool,
        currency: String,
        onAccountClick: @escaping (Account) -> Void,
        onAddAccountClick: @escaping () -> Void
    ) {
        self.accounts = accounts
        self.hideBalance = hideBalance
        self.currency = currency
        self.onAccountClick = onAccountClick
        self.onAddAccountClick = onAddAccountClick
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(accounts) { account in
                        let cardColor = Color(hex: account.colorHex)
                        let sub = AccountIconHelper.subtypeDisplayLabel(for: account.icon)
                        Button {
                            dismiss()
                            onAccountClick(account)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Circle()
                                        .fill(cardColor.opacity(0.2))
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Image(systemName: AccountIconHelper.systemImage(for: account.icon))
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(cardColor)
                                        )
                                    Spacer()
                                    if !account.includeInBalance {
                                        Image(systemName: "eye.slash")
                                            .font(.system(size: 12))
                                            .foregroundColor(palette.textSecondary)
                                    }
                                }
                                Text(account.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(palette.darkCardTextPrimary)
                                    .lineLimit(1)
                                if !sub.isEmpty {
                                    Text(sub)
                                        .font(.system(size: 10))
                                        .foregroundColor(palette.darkCardTextSecondary.opacity(0.7))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Divider().background(palette.darkCardTextSecondary.opacity(0.2))
                                Text(hideBalance ? "••••" : CurrencyFormatterHelper.format(account.balance, currency: account.currency.isEmpty ? currency : account.currency, decimals: 0))
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(cardColor)
                            }
                            .padding(14)
                            .frame(height: 130)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.darkCardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("All Accounts (\(accounts.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        dismiss()
                        onAddAccountClick()
                    } label: {
                        Image(systemName: "plus")
                            .foregroundColor(AppThemePalette.primaryAccent)
                    }
                }
            }
        }
    }
}
