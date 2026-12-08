import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import ExpenseTrackerCore
#if canImport(UIKit)
import UIKit
#endif

public struct ProfileTabView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore

    @State private var budgetInput: String
    @State private var showEditNameAlert = false
    @State private var editNameText = ""
    @State private var showImportGuide = false
    @State private var showExportSheet = false
    @State private var showResetConfirm = false
    @State private var showPrivacyPolicy = false

    @State private var importMode: ImportFileMode = .excelOrCSV
    @State private var showFileImporter = false
    @State private var shareURL: URL?
    @State private var showShareSheet = false
    @State private var alertMessage: String?
    @State private var selectedPhotoItem: PhotosPickerItem?

    @State private var customStart: Date
    @State private var customEnd: Date

    private enum ImportFileMode {
        case excelOrCSV
        case json
    }

    public init(store: ExpenseTrackerStore) {
        self.store = store
        _budgetInput = State(initialValue: String(format: "%.0f", store.budgetLimit))
        let s = store.budgetCustomStartDate > 0 ? DateMillisHelper.date(fromMillis: store.budgetCustomStartDate) : Date()
        let e = store.budgetCustomEndDate > 0 ? DateMillisHelper.date(fromMillis: store.budgetCustomEndDate) : Date().addingTimeInterval(30 * 86400)
        _customStart = State(initialValue: s)
        _customEnd = State(initialValue: e)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Personal Profile")
                    .font(.system(size: 24, weight: .black))
                    .tracking(-0.5)
                    .foregroundColor(palette.textPrimary)

                Text("Customize settings, security, backups, and preferences.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)

                // Profile Card
                HStack(spacing: 16) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        ZStack(alignment: .bottom) {
                            avatarView
                            Image(systemName: "camera.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.white)
                                .padding(.bottom, 4)
                                .frame(width: 60, height: 60, alignment: .bottom)
                                .background(Color.black.opacity(0.22))
                                .clipShape(Circle())
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(store.userName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Button {
                                editNameText = store.userName
                                showEditNameAlert = true
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(AppThemePalette.primaryAccent)
                            }
                        }

                        HStack(spacing: 5) {
                            Image(systemName: "shield.fill")
                                .font(.system(size: 11))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            Text("Smart Saver Elite")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(palette.background, in: RoundedRectangle(cornerRadius: 8))
                    }
                    Spacer()
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Budget & Currency Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Savings & Budget Target")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)

                    TextField("Budget Target (\(store.currencySymbol))", text: $budgetInput)
                        .keyboardType(.decimalPad)
                        .onChange(of: budgetInput) { _, newValue in
                            if let val = Double(newValue), val > 0 {
                                store.updateBudgetLimit(val)
                            }
                        }
                        .foregroundColor(palette.textPrimary)
                        .padding(14)
                        .background(palette.background, in: RoundedRectangle(cornerRadius: 14))

                    Text("Budget Cycle Period")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textPrimary)

                    HStack(spacing: 8) {
                        ForEach([("monthly", "Monthly"), ("weekly", "Weekly"), ("custom", "Custom")], id: \.0) { key, label in
                            let selected = store.budgetPeriodType == key
                            Button {
                                if key == "custom" && store.budgetCustomStartDate == 0 {
                                    store.updateBudgetPeriod(
                                        periodType: "custom",
                                        customStart: DateMillisHelper.millis(fromDate: customStart),
                                        customEnd: DateMillisHelper.millis(fromDate: customEnd)
                                    )
                                } else {
                                    store.updateBudgetPeriod(
                                        periodType: key,
                                        customStart: store.budgetCustomStartDate,
                                        customEnd: store.budgetCustomEndDate
                                    )
                                }
                            } label: {
                                Text(label)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(selected ? .white : palette.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(selected ? AppThemePalette.primaryAccent : palette.background, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if store.budgetPeriodType == "custom" {
                        VStack(spacing: 8) {
                            DatePicker("Start Date", selection: $customStart, displayedComponents: .date)
                                .onChange(of: customStart) { _, val in
                                    store.updateBudgetPeriod(
                                        periodType: "custom",
                                        customStart: DateMillisHelper.millis(fromDate: val),
                                        customEnd: DateMillisHelper.millis(fromDate: max(val, customEnd))
                                    )
                                }
                            DatePicker("End Date", selection: $customEnd, in: customStart..., displayedComponents: .date)
                                .onChange(of: customEnd) { _, val in
                                    store.updateBudgetPeriod(
                                        periodType: "custom",
                                        customStart: DateMillisHelper.millis(fromDate: customStart),
                                        customEnd: DateMillisHelper.millis(fromDate: val)
                                    )
                                }
                        }
                        .padding(12)
                        .background(palette.background, in: RoundedRectangle(cornerRadius: 12))
                        .tint(AppThemePalette.primaryAccent)
                    }

                    Text("Currency")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textPrimary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(CurrencyFormatterHelper.supportedCurrencies, id: \.symbol) { item in
                                let selected = store.currencySymbol == item.symbol
                                Button {
                                    store.updateCurrency(item.symbol)
                                } label: {
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(selected ? .white : palette.textPrimary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selected ? AppThemePalette.primaryAccent : palette.background, in: RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Backup & Export Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Backup & Export")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)

                    Button {
                        showImportGuide = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 20))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Import Logs")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Text("Import from Excel (.xlsx), CSV, or JSON backup")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(palette.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Divider().background(palette.background)

                    Button {
                        if store.expenses.isEmpty && store.debtsDues.isEmpty {
                            alertMessage = "No transactions or records to export yet."
                        } else {
                            showExportSheet = true
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 20))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Export Logs")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Text("Export to Excel (.xlsx), PDF, CSV, or JSON")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(palette.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Security & Privacy Card
                VStack(alignment: .leading, spacing: 14) {
                    Text("App Security & Privacy")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)

                    toggleRow(
                        icon: BiometricService.biometrySystemImage(),
                        title: "\(BiometricService.biometryLabel()) Lock",
                        subtitle: "Require authentication on app launch",
                        isOn: Binding(
                            get: { store.biometricsEnabled },
                            set: { store.updateBiometricsEnabled($0) }
                        )
                    )

                    Divider().background(palette.background)

                    toggleRow(
                        icon: "eye.slash.fill",
                        title: "Hide Balance",
                        subtitle: "Mask totals on Home page",
                        isOn: Binding(
                            get: { store.hideBalance },
                            set: { store.updateHideBalance($0) }
                        )
                    )

                    Divider().background(palette.background)

                    toggleRow(
                        icon: "eye.fill",
                        title: "Hide Income Logs",
                        subtitle: "Filter out income from lists",
                        isOn: Binding(
                            get: { store.hideIncome },
                            set: { store.updateHideIncome($0) }
                        )
                    )

                    Divider().background(palette.background)

                    Button {
                        showPrivacyPolicy = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "hand.raised.fill")
                                .font(.system(size: 20))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("View Privacy Policy")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Text("Read our 100% offline data policy")
                                    .font(.system(size: 11))
                                    .foregroundColor(palette.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(palette.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Theme Card
                VStack(alignment: .leading, spacing: 12) {
                    Text("App Theme")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    toggleRow(
                        icon: store.themeSelection == "Dark" ? "moon.fill" : "sun.max.fill",
                        title: "Dark Mode",
                        subtitle: store.themeSelection == "Dark" ? "Dark theme active" : "Light theme active",
                        isOn: Binding(
                            get: { store.themeSelection == "Dark" },
                            set: { store.updateTheme($0 ? "Dark" : "Light") }
                        )
                    )
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Reset Card
                VStack(alignment: .leading, spacing: 12) {
                    Text("Account Management")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    Button {
                        showResetConfirm = true
                    } label: {
                        Label("Wipe & Reset App Data", systemImage: "trash.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Credits Card
                VStack(spacing: 6) {
                    Text("Azwad Abrar Nabil")
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(palette.textPrimary)
                    Text("Original Expense Tracker by Azwad Abrar Nabil • Native iOS Port")
                        .font(.system(size: 12))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                    Text("v3.0.0 (iOS)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(palette.textSecondary.opacity(0.8))
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(18)
                .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 108)
        }
        .background(palette.background.ignoresSafeArea())
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                guard let data = try? await newItem?.loadTransferable(type: Data.self) else { return }
                let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                    ?? FileManager.default.temporaryDirectory
                let avatarURL = appSupport.appendingPathComponent("profile_avatar.jpg")
                try? FileManager.default.createDirectory(at: appSupport, withIntermediateDirectories: true)
                try? data.write(to: avatarURL)
                store.updateProfileImagePath(avatarURL.path)
            }
        }
        .alert("Edit Username", isPresented: $showEditNameAlert) {
            TextField("Username", text: $editNameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") { store.updateUserName(editNameText) }
        }
        .alert("Wipe & Reset App Data", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) { store.resetAllData() }
        } message: {
            Text("Are you sure you want to delete all transaction logs, accounts, debts, and schedules? This cannot be undone.")
        }
        .alert("Notice", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
        .sheet(isPresented: $showImportGuide) {
            ExcelImportGuideSheet(
                onChooseExcelOrCSV: {
                    importMode = .excelOrCSV
                    showFileImporter = true
                },
                onChooseJSON: {
                    importMode = .json
                    showFileImporter = true
                }
            )
            .environment(\.appPalette, palette)
        }
        .confirmationDialog("Export Records", isPresented: $showExportSheet, titleVisibility: .visible) {
            Button("Excel Spreadsheet (.xlsx)") { exportFile(ext: "xlsx") }
            Button("PDF Financial Report (.pdf)") { exportFile(ext: "pdf") }
            Button("CSV Spreadsheet (.csv)") { exportFile(ext: "csv") }
            Button("JSON Full Backup (.json)") { exportFile(ext: "json") }
            Button("Cancel", role: .cancel) {}
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: importMode == .json
                ? [.json]
                : [
                    UTType(filenameExtension: "xlsx") ?? .data,
                    .commaSeparatedText,
                    .plainText,
                    .data
                ],
            allowsMultipleSelection: false
        ) { result in
            handleImportResult(result)
        }
        .sheet(isPresented: $showShareSheet) {
            if let shareURL {
                ActivityShareView(activityItems: [shareURL])
            }
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            privacyPolicySheet
        }
    }

    @ViewBuilder
    private var avatarView: some View {
        #if canImport(UIKit)
        if let path = store.profileImagePath, let img = UIImage(contentsOfFile: path) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 60, height: 60)
                .clipShape(Circle())
        } else {
            Circle()
                .fill(palette.background)
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: "person.fill")
                        .font(.system(size: 26))
                        .foregroundColor(AppThemePalette.primaryAccent)
                )
        }
        #else
        Circle()
            .fill(palette.background)
            .frame(width: 60, height: 60)
        #endif
    }

    private func toggleRow(icon: String, title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(AppThemePalette.primaryAccent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(palette.textPrimary)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(palette.textSecondary)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(AppThemePalette.primaryAccent)
        }
    }

    private func exportFile(ext: String) {
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "expenses_and_debts_export.\(ext)"
        let url = tempDir.appendingPathComponent(fileName)
        do {
            let data: Data
            switch ext {
            case "xlsx":
                data = store.exportXLSXData()
            case "pdf":
                data = PDFExporter.exportAllData(expenses: store.expenses, debtsDues: store.debtsDues, currency: store.currencySymbol)
            case "csv":
                data = store.exportCSVData()
            default:
                data = try store.exportJSONData()
            }
            try data.write(to: url, options: .atomic)
            shareURL = url
            showShareSheet = true
        } catch {
            alertMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let count: Int
                if importMode == .json || url.pathExtension.lowercased() == "json" {
                    count = store.importJSONBackup(data: data)
                } else {
                    count = store.importExcelOrCSV(data: data)
                }
                alertMessage = count > 0
                    ? "Successfully imported \(count) records!"
                    : "No valid records found in the selected file."
            } catch {
                alertMessage = "Import failed: \(error.localizedDescription)"
            }
        case .failure(let error):
            alertMessage = "Import cancelled or failed: \(error.localizedDescription)"
        }
    }

    private var privacyPolicySheet: some View {
        NavigationStack {
            ScrollView {
                Text("""
                Expense Tracker (iOS) — Privacy Policy

                1. 100% Offline Data Storage
                All transactions, wallet balances, debt records, and recurring schedules are stored strictly on your local iPhone/iPad storage. The App does not collect, store, transmit, or share any personal or financial data over the internet.

                2. Local Permissions & Usage
                • Face ID / Touch ID: Used strictly on-device via LocalAuthentication to protect access to your financial ledger.
                • Notifications: Used locally via UserNotifications for daily reminders and budget threshold alerts.
                • Photos: Used only when you choose a local profile avatar.

                3. Data Portability
                Excel (.xlsx), PDF, CSV, and JSON exports are generated entirely on-device and shared only where you choose.
                """)
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { showPrivacyPolicy = false }
                        .foregroundColor(AppThemePalette.primaryAccent)
                }
            }
        }
    }
}

#if canImport(UIKit)
private struct ActivityShareView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#else
private struct ActivityShareView: View {
    let activityItems: [Any]
    var body: some View { EmptyView() }
}
#endif
