import SwiftUI
import ExpenseTrackerCore

public struct AddAccountSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let accountToEdit: Account?
    public let currency: String
    public let onConfirm: (_ name: String, _ balance: Double, _ colorHex: String, _ icon: String, _ includeInBalance: Bool) -> Void
    public let onDelete: (() -> Void)?

    @State private var name: String
    @State private var balanceStr: String
    @State private var selectedType: String
    @State private var selectedSubtype: String
    @State private var bankName: String
    @State private var selectedColorHex: String
    @State private var includeInBalance: Bool

    private let colorsPalette = [
        "#EA3B35", "#4CAF50", "#2196F3", "#FF9800",
        "#9C27B0", "#009688", "#3F51B5", "#767677"
    ]

    private let mainTypes: [(key: String, label: String, icon: String)] = [
        ("wallet", "Cash", "wallet.pass.fill"),
        ("bank", "Bank", "building.columns.fill"),
        ("card", "Card", "creditcard.fill"),
        ("savings", "Savings", "banknote.fill")
    ]

    public init(
        accountToEdit: Account? = nil,
        currency: String,
        onConfirm: @escaping (_ name: String, _ balance: Double, _ colorHex: String, _ icon: String, _ includeInBalance: Bool) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.accountToEdit = accountToEdit
        self.currency = currency
        self.onConfirm = onConfirm
        self.onDelete = onDelete

        let parsed: (type: String, subtype: String, bankName: String) = accountToEdit.map {
            AccountIconHelper.parseIconString($0.icon)
        } ?? (type: "wallet", subtype: "standard", bankName: "")
        _name = State(initialValue: accountToEdit?.name ?? "")
        _balanceStr = State(initialValue: accountToEdit.map { String(format: "%.2f", $0.balance) } ?? "")
        _selectedType = State(initialValue: parsed.type)
        _selectedSubtype = State(initialValue: parsed.subtype)
        _bankName = State(initialValue: parsed.bankName)
        _selectedColorHex = State(initialValue: accountToEdit?.colorHex ?? "#EA3B35")
        _includeInBalance = State(initialValue: accountToEdit?.includeInBalance ?? true)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Account Name")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("e.g. City Bank, Cash", text: $name)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Balance (\(currency))")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("0.00", text: $balanceStr)
                            .keyboardType(.decimalPad)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Account Type")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(mainTypes, id: \.key) { item in
                                let selected = selectedType == item.key
                                Button {
                                    selectedType = item.key
                                    selectedSubtype = "standard"
                                } label: {
                                    VStack(spacing: 5) {
                                        Image(systemName: item.icon)
                                            .font(.system(size: 18))
                                        Text(item.label)
                                            .font(.system(size: 11, weight: .bold))
                                    }
                                    .foregroundColor(selected ? .white : palette.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selected ? AppThemePalette.primaryAccent : palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Subtype selector
                    if selectedType == "bank" {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Bank Type")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            HStack(spacing: 6) {
                                ForEach([("standard", "Traditional Bank"), ("mobile", "Mobile Banking")], id: \.0) { key, label in
                                    let selected = key == "standard" ? selectedSubtype == "standard" : selectedSubtype != "standard"
                                    Button {
                                        selectedSubtype = key == "standard" ? "standard" : "bkash"
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(selected ? .white : palette.textPrimary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(selected ? AppThemePalette.primaryAccent : .clear, in: RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                            if selectedSubtype != "standard" {
                                Text("Mobile Provider")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                                HStack(spacing: 8) {
                                    ForEach([("bkash", "bKash"), ("nagad", "Nagad"), ("rocket", "Rocket")], id: \.0) { key, label in
                                        let selected = selectedSubtype == key
                                        Button {
                                            selectedSubtype = key
                                        } label: {
                                            Text(label)
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(selected ? AppThemePalette.primaryAccent : palette.textPrimary)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 8)
                                                .background(selected ? AppThemePalette.primaryAccent.opacity(0.15) : palette.cardSurface, in: RoundedRectangle(cornerRadius: 8))
                                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? AppThemePalette.primaryAccent : .clear, lineWidth: 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    } else if selectedType == "card" {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Card Network")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach([("visa", "Visa"), ("mastercard", "Mastercard"), ("amex", "Amex")], id: \.0) { key, label in
                                    let selected = selectedSubtype == key || (selectedSubtype == "standard" && key == "visa")
                                    Button {
                                        selectedSubtype = key
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(selected ? AppThemePalette.primaryAccent : palette.textPrimary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(selected ? AppThemePalette.primaryAccent.opacity(0.15) : palette.cardSurface, in: RoundedRectangle(cornerRadius: 8))
                                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? AppThemePalette.primaryAccent : .clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    } else if selectedType == "savings" {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Savings Scheme")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            let opts = [("fd", "Fixed Deposit"), ("pf", "Provident Fund"), ("pension", "Pension"), ("mf", "Mutual Fund")]
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(opts, id: \.0) { key, label in
                                    let selected = selectedSubtype == key || (selectedSubtype == "standard" && key == "fd")
                                    Button {
                                        selectedSubtype = key
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(selected ? AppThemePalette.primaryAccent : palette.textPrimary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(selected ? AppThemePalette.primaryAccent.opacity(0.15) : palette.cardSurface, in: RoundedRectangle(cornerRadius: 8))
                                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? AppThemePalette.primaryAccent : .clear, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    if (selectedType == "bank" && selectedSubtype == "standard") || selectedType == "card" {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Bank Name (e.g. City Bank, HSBC)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.textSecondary)
                            TextField("Optional bank name", text: $bankName)
                                .foregroundColor(palette.textPrimary)
                                .padding(14)
                                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // Theme Color Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Theme Color")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        HStack {
                            ForEach(colorsPalette, id: \.self) { hex in
                                let selected = selectedColorHex == hex
                                Button {
                                    selectedColorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle().stroke(selected ? palette.textPrimary : .clear, lineWidth: 2.5)
                                        )
                                        .overlay(
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(.white)
                                                .opacity(selected ? 1 : 0)
                                        )
                                }
                                .buttonStyle(.plain)
                                if hex != colorsPalette.last { Spacer() }
                            }
                        }
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Include in Total Balance")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("Count toward main dashboard balance")
                                .font(.system(size: 11))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: $includeInBalance)
                            .labelsHidden()
                            .tint(AppThemePalette.primaryAccent)
                    }
                    .padding(14)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    Button {
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanName.isEmpty else { return }
                        let bal = Double(balanceStr) ?? 0.0
                        let icon = AccountIconHelper.buildIconString(type: selectedType, subtype: selectedSubtype, bankName: bankName)
                        onConfirm(cleanName, bal, selectedColorHex, icon, includeInBalance)
                        dismiss()
                    } label: {
                        Text(accountToEdit == nil ? "Create Account" : "Save Changes")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? palette.textSecondary.opacity(0.35)
                                    : AppThemePalette.primaryAccent,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .buttonStyle(.plain)

                    if let accountToEdit, accountToEdit.id != 1, let onDelete {
                        Button {
                            onDelete()
                            dismiss()
                        } label: {
                            Text("Delete Account")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(AppThemePalette.primaryAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(accountToEdit == nil ? "Create Account" : "Edit Account")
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
