import SwiftUI
import ExpenseTrackerCore

public struct AddExpenseSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let initialCategory: String
    public let existingCategories: [String]
    public let accounts: [Account]
    public let currency: String
    public let onConfirm: (_ amount: Double, _ description: String, _ category: String, _ type: String, _ accountId: Int?, _ tags: String) -> Void

    @State private var amountText = ""
    @State private var descriptionText = ""
    @State private var transactionType = "EXPENSE"
    @State private var categoryText: String
    @State private var tagsText = ""
    @State private var selectedAccountId: Int?

    public init(
        initialCategory: String = "",
        existingCategories: [String],
        accounts: [Account],
        currency: String,
        onConfirm: @escaping (_ amount: Double, _ description: String, _ category: String, _ type: String, _ accountId: Int?, _ tags: String) -> Void
    ) {
        self.initialCategory = initialCategory
        self.existingCategories = existingCategories
        self.accounts = accounts
        self.currency = currency
        self.onConfirm = onConfirm
        _categoryText = State(initialValue: initialCategory)
        _selectedAccountId = State(initialValue: accounts.first(where: { $0.id == 1 })?.id ?? accounts.first?.id)
    }

    private var evaluatedAmount: Double? {
        MathEvaluator.evaluate(amountText)
    }

    private var hasOperators: Bool {
        amountText.contains(where: { "+-*/()".contains($0) })
    }

    private var quickCategories: [String] {
        if transactionType == "INCOME" {
            return ["Salary", "Freelance", "Investment", "Tuition", "Gift", "Other"]
        }
        let filtered = existingCategories.filter {
            !["Salary", "Freelance", "Investment", "Tuition"].contains($0)
        }
        var combined = filtered + ["Food", "Shopping", "Bills", "Travel", "Other"]
        var seen = Set<String>()
        combined = combined.filter { seen.insert($0).inserted }
        return combined
    }

    private var activeColor: Color {
        transactionType == "EXPENSE" ? AppThemePalette.primaryAccent : AppThemePalette.incomeGreen
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Expense / Income Toggle
                    HStack(spacing: 6) {
                        ForEach([("EXPENSE", "Expense"), ("INCOME", "Income")], id: \.0) { key, label in
                            let selected = transactionType == key
                            let bg: Color = selected ? (key == "EXPENSE" ? AppThemePalette.primaryAccent : AppThemePalette.incomeGreen) : .clear
                            Button {
                                transactionType = key
                                categoryText = ""
                            } label: {
                                Text(label)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(bg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Amount with Live Inline Math Parser
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Amount (\(currency)) — supports math like 250+45*2")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)

                        TextField("e.g. 150 + 45 * 1.05", text: $amountText)
                            .keyboardType(.numbersAndPunctuation)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        if let val = evaluatedAmount, hasOperators {
                            Text("= \(CurrencyFormatterHelper.format(val, currency: currency))")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(activeColor)
                                .padding(.leading, 4)
                        }
                    }

                    // Description
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("What was this for?", text: $descriptionText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // Category
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("e.g. Food, Salary, Bills", text: $categoryText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // Quick Select Category
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Quick Select Category")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickCategories, id: \.self) { cat in
                                    let isSelected = categoryText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == cat.lowercased()
                                    Button {
                                        categoryText = cat
                                    } label: {
                                        Text(cat)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(isSelected ? .white : palette.textPrimary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(isSelected ? activeColor : palette.cardSurface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Tags
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tags (optional, comma-separated)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("e.g. work, cafe", text: $tagsText)
                            .foregroundColor(palette.textPrimary)
                            .padding(14)
                            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // Account Picker
                    if !accounts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Account")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.textSecondary)

                            Menu {
                                ForEach(accounts) { acc in
                                    Button(acc.name) {
                                        selectedAccountId = acc.id
                                    }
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
                                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }

                    Button {
                        if let amt = evaluatedAmount, amt > 0 {
                            let finalCat = categoryText.trimmingCharacters(in: .whitespacesAndNewlines)
                            onConfirm(
                                amt,
                                descriptionText.trimmingCharacters(in: .whitespacesAndNewlines),
                                finalCat.isEmpty ? "Other" : finalCat,
                                transactionType,
                                selectedAccountId,
                                tagsText.trimmingCharacters(in: .whitespacesAndNewlines)
                            )
                            dismiss()
                        }
                    } label: {
                        Text("Save Transaction")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                (evaluatedAmount ?? 0) > 0 ? activeColor : palette.textSecondary.opacity(0.35),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                    }
                    .disabled((evaluatedAmount ?? 0) <= 0)
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Add Transaction")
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
