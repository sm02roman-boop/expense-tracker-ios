import SwiftUI
import ExpenseTrackerCore

public struct AddDebtDueSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let accounts: [Account]
    public let currency: String
    public let onConfirm: (_ personName: String, _ amount: Double, _ description: String, _ type: String, _ dueDate: Int64?, _ accountId: Int?, _ addToAccountNow: Bool) -> Void

    @State private var personName = ""
    @State private var amountStr = ""
    @State private var descriptionText = ""
    @State private var type = "DEBT"
    @State private var selectedAccountId: Int?
    @State private var addToAccountNow = false
    @State private var hasDueDate = false
    @State private var dueDate = Date().addingTimeInterval(7 * 86400)

    public init(
        accounts: [Account],
        currency: String,
        onConfirm: @escaping (_ personName: String, _ amount: Double, _ description: String, _ type: String, _ dueDate: Int64?, _ accountId: Int?, _ addToAccountNow: Bool) -> Void
    ) {
        self.accounts = accounts
        self.currency = currency
        self.onConfirm = onConfirm
        _selectedAccountId = State(initialValue: accounts.first(where: { $0.id == 1 })?.id ?? accounts.first?.id)
    }

    private var parsedAmount: Double { Double(amountStr) ?? 0.0 }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Type Segmented Control
                    HStack(spacing: 6) {
                        ForEach([("DEBT", "I Owe (Debt)"), ("DUE", "Owed to Me (Due)")], id: \.0) { key, label in
                            let selected = type == key
                            Button {
                                type = key
                            } label: {
                                Text(label)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selected ? AppThemePalette.primaryAccent : .clear, in: RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Person's Name")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("Who is this with?", text: $personName)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Amount (\(currency))")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("0.00", text: $amountStr)
                            .keyboardType(.decimalPad)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Reason / Note")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("e.g. Dinner split, Rent loan", text: $descriptionText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    if !accounts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Account")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            Menu {
                                ForEach(accounts) { acc in
                                    Button(acc.name) { selectedAccountId = acc.id }
                                }
                            } label: {
                                HStack {
                                    Text(accounts.first(where: { $0.id == selectedAccountId })?.name ?? "Select Account")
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

                        if selectedAccountId != nil {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(type == "DEBT" ? "Add amount to account now?" : "Deduct amount from account now?")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(palette.textPrimary)
                                    Text(type == "DEBT" ? "Record as income (you received the money)" : "Record as expense (you already paid the money)")
                                        .font(.system(size: 11))
                                        .foregroundColor(palette.textSecondary)
                                }
                                Spacer()
                                Toggle("", isOn: $addToAccountNow)
                                    .labelsHidden()
                                    .tint(AppThemePalette.primaryAccent)
                            }
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Set Due Date (Optional)", isOn: $hasDueDate)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .tint(AppThemePalette.primaryAccent)

                        if hasDueDate {
                            DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .tint(AppThemePalette.primaryAccent)
                        }
                    }
                    .padding(14)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    Button {
                        let cleanPerson = personName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanPerson.isEmpty, parsedAmount > 0 else { return }
                        let cleanDesc = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalDesc = cleanDesc.isEmpty ? "Debt/Receivable log" : cleanDesc
                        let dueMillis: Int64? = hasDueDate ? DateMillisHelper.millis(fromDate: dueDate) : nil
                        onConfirm(cleanPerson, parsedAmount, finalDesc, type, dueMillis, selectedAccountId, addToAccountNow)
                        dismiss()
                    } label: {
                        Text("Save Record")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                (!personName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedAmount > 0)
                                    ? AppThemePalette.primaryAccent
                                    : palette.textSecondary.opacity(0.35),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                    .disabled(personName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsedAmount <= 0)
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Add Debt / Receivable")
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
