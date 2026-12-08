import SwiftUI

public struct ExcelImportGuideSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public let onChooseExcelOrCSV: () -> Void
    public let onChooseJSON: () -> Void

    public init(onChooseExcelOrCSV: @escaping () -> Void, onChooseJSON: @escaping () -> Void) {
        self.onChooseExcelOrCSV = onChooseExcelOrCSV
        self.onChooseJSON = onChooseJSON
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Import your existing financial records from the Android or Desktop Expense Tracker app.")
                        .font(.system(size: 14))
                        .foregroundColor(palette.textSecondary)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("SUPPORTED EXCEL SHEETS (.xlsx / .csv)")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1)
                            .foregroundColor(AppThemePalette.primaryAccent)

                        sheetRow(name: "Accounts", cols: "Name, Balance, ColorHex, Icon, Currency, IncludeInBalance")
                        sheetRow(name: "Expenses", cols: "Date, Category, Description, Amount, Type, Account, ToAccount, Tags")
                        sheetRow(name: "Debts & Receivables", cols: "Date, Person, Type, Description, Amount, Due Date, Status")
                        sheetRow(name: "Planned Transactions", cols: "Title, Amount, Category, Type, Account, Start Date, Interval Type")
                    }
                    .padding(16)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("JSON BACKUP (.json)")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1)
                            .foregroundColor(AppThemePalette.primaryAccent)
                        Text("Full snapshot restore including accounts, transactions, debts/receivables, and recurring schedules.")
                            .font(.system(size: 13))
                            .foregroundColor(palette.textSecondary)
                    }
                    .padding(16)
                    .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button {
                        dismiss()
                        onChooseExcelOrCSV()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.badge.plus")
                            Text("Choose Excel / CSV File (.xlsx, .csv)")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    Button {
                        dismiss()
                        onChooseJSON()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "curlybraces")
                            Text("Restore JSON Backup (.json)")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundColor(palette.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Import Records")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
    }

    private func sheetRow(name: String, cols: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(palette.textPrimary)
            Text(cols)
                .font(.system(size: 11))
                .foregroundColor(palette.textSecondary)
        }
    }
}
