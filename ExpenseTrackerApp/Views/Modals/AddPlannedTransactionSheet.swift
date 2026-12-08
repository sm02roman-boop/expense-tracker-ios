import SwiftUI
import ExpenseTrackerCore

public struct AddPlannedTransactionSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let plannedToEdit: PlannedTransaction?
    public let accounts: [Account]
    public let existingCategories: [String]
    public let currency: String
    public let onConfirm: (_ title: String, _ amount: Double, _ category: String, _ type: String, _ accountId: Int, _ startDate: Int64, _ intervalType: String, _ intervalN: Int, _ oneTime: Bool, _ description: String) -> Void
    public let onDelete: (() -> Void)?

    @State private var title: String
    @State private var amountStr: String
    @State private var transactionType: String
    @State private var category: String
    @State private var selectedAccountId: Int
    @State private var descriptionText: String
    @State private var oneTime: Bool
    @State private var intervalType: String
    @State private var intervalNStr: String
    @State private var startDate: Date

    private let intervalOptions = [
        ("DAY", "Day(s)"),
        ("WEEK", "Week(s)"),
        ("MONTH", "Month(s)"),
        ("YEAR", "Year(s)")
    ]

    public init(
        plannedToEdit: PlannedTransaction? = nil,
        accounts: [Account],
        existingCategories: [String],
        currency: String,
        onConfirm: @escaping (_ title: String, _ amount: Double, _ category: String, _ type: String, _ accountId: Int, _ startDate: Int64, _ intervalType: String, _ intervalN: Int, _ oneTime: Bool, _ description: String) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.plannedToEdit = plannedToEdit
        self.accounts = accounts
        self.existingCategories = existingCategories
        self.currency = currency
        self.onConfirm = onConfirm
        self.onDelete = onDelete

        _title = State(initialValue: plannedToEdit?.title ?? "")
        _amountStr = State(initialValue: plannedToEdit.map { String(format: "%.2f", $0.amount) } ?? "")
        _transactionType = State(initialValue: plannedToEdit?.type ?? "EXPENSE")
        _category = State(initialValue: plannedToEdit?.category ?? "")
        _selectedAccountId = State(initialValue: plannedToEdit?.accountId ?? accounts.first(where: { $0.id == 1 })?.id ?? accounts.first?.id ?? 1)
        _descriptionText = State(initialValue: plannedToEdit?.description ?? "")
        _oneTime = State(initialValue: plannedToEdit?.oneTime ?? false)
        _intervalType = State(initialValue: plannedToEdit?.intervalType ?? "MONTH")
        _intervalNStr = State(initialValue: plannedToEdit.map { "\($0.intervalN)" } ?? "1")
        _startDate = State(initialValue: plannedToEdit.map { DateMillisHelper.date(fromMillis: $0.startDate) } ?? Date())
    }

    private var quickCategories: [String] {
        if transactionType == "INCOME" {
            return ["Salary", "Freelance", "Investment", "Tuition", "Gift", "Other"]
        }
        var combined = existingCategories.filter { !["Salary", "Freelance", "Investment", "Tuition"].contains($0) }
            + ["Food", "Shopping", "Bills", "Travel", "Other"]
        var seen = Set<String>()
        combined = combined.filter { seen.insert($0).inserted }
        return combined
    }

    private var parsedAmount: Double { Double(amountStr) ?? 0.0 }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Type toggle
                    HStack(spacing: 6) {
                        ForEach([("EXPENSE", "Expense"), ("INCOME", "Income")], id: \.0) { key, label in
                            let selected = transactionType == key
                            let bg: Color = selected ? (key == "EXPENSE" ? AppThemePalette.primaryAccent : AppThemePalette.incomeGreen) : .clear
                            Button {
                                transactionType = key
                                category = ""
                            } label: {
                                Text(label)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(bg, in: RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Title (e.g. Rent, Spotify, Salary)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("Title", text: $title)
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

                    if !accounts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Account to charge / deposit")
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
                    }

                    DatePicker("Start / First Due Date", selection: $startDate, displayedComponents: .date)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .padding(14)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                        .tint(AppThemePalette.primaryAccent)

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("One-Time Scheduled")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("Log once and mark completed")
                                .font(.system(size: 11))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: $oneTime)
                            .labelsHidden()
                            .tint(AppThemePalette.primaryAccent)
                    }
                    .padding(14)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))

                    if !oneTime {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Every")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                                TextField("1", text: $intervalNStr)
                                    .keyboardType(.numberPad)
                                    .foregroundColor(palette.textPrimary)
                                    .padding(14)
                                    .frame(width: 80)
                                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Interval Type")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                                Menu {
                                    ForEach(intervalOptions, id: \.0) { key, label in
                                        Button(label) { intervalType = key }
                                    }
                                } label: {
                                    HStack {
                                        Text(intervalOptions.first(where: { $0.0 == intervalType })?.1 ?? "Month(s)")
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

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("e.g. Bills, Rent, Salary", text: $category)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickCategories, id: \.self) { cat in
                                let isSelected = category.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == cat.lowercased()
                                let activeColor = transactionType == "EXPENSE" ? AppThemePalette.primaryAccent : AppThemePalette.incomeGreen
                                Button {
                                    category = cat
                                } label: {
                                    Text(cat)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(isSelected ? .white : palette.textPrimary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? activeColor : palette.cardSurface, in: RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Note (Optional)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("Optional description", text: $descriptionText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanTitle.isEmpty, parsedAmount > 0 else { return }
                        let n = max(1, Int(intervalNStr) ?? 1)
                        let cleanCat = category.trimmingCharacters(in: .whitespacesAndNewlines)
                        let startMs = DateMillisHelper.millis(fromDate: startDate)
                        onConfirm(
                            cleanTitle,
                            parsedAmount,
                            cleanCat.isEmpty ? "Other" : cleanCat,
                            transactionType,
                            selectedAccountId,
                            startMs,
                            intervalType,
                            n,
                            oneTime,
                            descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        dismiss()
                    } label: {
                        Text(plannedToEdit == nil ? "Schedule" : "Save Changes")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                (!title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedAmount > 0)
                                    ? AppThemePalette.primaryAccent
                                    : palette.textSecondary.opacity(0.35),
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsedAmount <= 0)
                    .buttonStyle(.plain)

                    if plannedToEdit != nil, let onDelete {
                        Button {
                            onDelete()
                            dismiss()
                        } label: {
                            Text("Delete Scheduled Payment")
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
            .navigationTitle(plannedToEdit == nil ? "Schedule Transaction" : "Edit Scheduled")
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
