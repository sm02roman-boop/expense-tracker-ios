import SwiftUI
import ExpenseTrackerCore

public struct ExpenseItemRow: View {
    @Environment(\.appPalette) private var palette
    public let expense: Expense
    public let accounts: [Account]
    public let currency: String
    public let onDelete: () -> Void

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "MMM dd, yyyy, h:mm a"
        return df
    }()

    public init(
        expense: Expense,
        accounts: [Account],
        currency: String,
        onDelete: @escaping () -> Void
    ) {
        self.expense = expense
        self.accounts = accounts
        self.currency = currency
        self.onDelete = onDelete
    }

    public var body: some View {
        let style = CategoryStyleHelper.style(for: expense.category, palette: palette)
        let account = accounts.first { $0.id == expense.accountId }
        let toAccount = accounts.first { $0.id == expense.toAccountId }
        let isIncome = expense.type == "INCOME"
        let isTransfer = expense.type == "TRANSFER"
        let accountColor = account.map { Color(hex: $0.colorHex) } ?? AppThemePalette.primaryAccent
        let dateStr = Self.dateFormatter.string(from: DateMillisHelper.date(fromMillis: expense.date))

        let amountColor: Color = isIncome
            ? AppThemePalette.incomeGreen
            : (isTransfer ? palette.textPrimary : AppThemePalette.expenseRed)
        let prefix = isIncome ? "+" : (isTransfer ? "" : "-")

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.background)
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: style.systemImage)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(style.tint)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(expense.description.isEmpty ? expense.category : expense.description)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .lineLimit(1)
                    Text("\(dateStr) • \(expense.category)")
                        .font(.system(size: 11))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Text("\(prefix)\(CurrencyFormatterHelper.format(expense.amount, currency: currency))")
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(amountColor)

                Button(action: onDelete) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 14))
                        .foregroundColor(AppThemePalette.primaryAccent)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
            }

            if account != nil || !expense.tagsList.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        if let account {
                            let label = (isTransfer && toAccount != nil)
                                ? "\(account.name) ➔ \(toAccount!.name)"
                                : account.name
                            Text(label)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(accountColor)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(accountColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }

                        ForEach(expense.tagsList, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(palette.textSecondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(palette.cardSurface.opacity(0.8), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .stroke(palette.textSecondary.opacity(0.3), lineWidth: 0.5)
                                )
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
