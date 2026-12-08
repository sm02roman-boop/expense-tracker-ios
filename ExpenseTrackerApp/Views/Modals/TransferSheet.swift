import SwiftUI
import ExpenseTrackerCore

public struct TransferSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let accounts: [Account]
    public let currency: String
    public let onConfirm: (_ fromId: Int, _ toId: Int, _ amount: Double, _ description: String) -> Void

    @State private var fromAccountId: Int?
    @State private var toAccountId: Int?
    @State private var amountStr = ""
    @State private var descriptionText = ""

    public init(
        accounts: [Account],
        currency: String,
        onConfirm: @escaping (_ fromId: Int, _ toId: Int, _ amount: Double, _ description: String) -> Void
    ) {
        self.accounts = accounts
        self.currency = currency
        self.onConfirm = onConfirm
        _fromAccountId = State(initialValue: accounts.first?.id)
        _toAccountId = State(initialValue: accounts.dropFirst().first?.id ?? accounts.first?.id)
    }

    private var fromAccount: Account? { accounts.first { $0.id == fromAccountId } }
    private var toAccount: Account? { accounts.first { $0.id == toAccountId } }
    private var isSelfTransfer: Bool { fromAccountId != nil && fromAccountId == toAccountId }
    private var parsedAmount: Double { Double(amountStr) ?? 0.0 }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    accountMenu(title: "Source Account", selectedName: fromAccount?.name ?? "Select Source") { id in
                        fromAccountId = id
                    }

                    accountMenu(title: "Destination Account", selectedName: toAccount?.name ?? "Select Destination") { id in
                        toAccountId = id
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Transfer Amount (\(currency))")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("0.00", text: $amountStr)
                            .keyboardType(.decimalPad)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Note / Description")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("Optional note", text: $descriptionText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    if isSelfTransfer {
                        Text("Source and Destination accounts must be different.")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(AppThemePalette.primaryAccent)
                    }

                    Button {
                        guard let from = fromAccount, let to = toAccount, parsedAmount > 0, !isSelfTransfer else { return }
                        let trimmed = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
                        let desc = trimmed.isEmpty ? "Transfer: \(from.name) ➔ \(to.name)" : trimmed
                        onConfirm(from.id, to.id, parsedAmount, desc)
                        dismiss()
                    } label: {
                        Text("Transfer Funds")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                (fromAccount != nil && toAccount != nil && parsedAmount > 0 && !isSelfTransfer)
                                    ? AppThemePalette.primaryAccent
                                    : palette.textSecondary.opacity(0.35),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                    .disabled(fromAccount == nil || toAccount == nil || parsedAmount <= 0 || isSelfTransfer)
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Transfer Funds")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
    }

    private func accountMenu(title: String, selectedName: String, onSelect: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(palette.textSecondary)
            Menu {
                ForEach(accounts) { acc in
                    Button("\(acc.name) (\(CurrencyFormatterHelper.format(acc.balance, currency: acc.currency, decimals: 0)))") {
                        onSelect(acc.id)
                    }
                }
            } label: {
                HStack {
                    Text(selectedName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                }
                .padding(14)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}
