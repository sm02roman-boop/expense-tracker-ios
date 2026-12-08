import SwiftUI
import ExpenseTrackerCore

public struct MainContainerView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore

    @State private var currentTab: MainAppTab = .home
    @State private var activeHistorySection = "transactions"
    @State private var showAddChoiceMenu = false

    @State private var showAddExpense = false
    @State private var prefillCategory = ""
    @State private var showAddDebtDue = false
    @State private var showTransfer = false
    @State private var showAddAccount = false
    @State private var accountToEdit: Account?
    @State private var viewedAccount: Account?
    @State private var showAllAccounts = false
    @State private var showAddPlanned = false
    @State private var plannedToEdit: PlannedTransaction?
    @State private var showEditBudget = false
    @State private var showNotifications = false

    @State private var accountPendingDelete: Account?

    public init(store: ExpenseTrackerStore) {
        self.store = store
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch currentTab {
                case .home:
                    HomeTabView(
                        store: store,
                        onAddExpense: { category in
                            prefillCategory = category
                            showAddExpense = true
                        },
                        onNavigateTab: { tab, section in
                            if let section {
                                activeHistorySection = section
                            }
                            currentTab = tab
                        },
                        onShowNotifications: {
                            store.markNotificationsAsRead()
                            showNotifications = true
                        },
                        onEditBudget: { showEditBudget = true },
                        onAddAccount: { showAddAccount = true },
                        onAccountClick: { acc in viewedAccount = acc },
                        onTransferClick: { showTransfer = true },
                        onViewAllAccounts: { showAllAccounts = true },
                        onAddPlanned: { showAddPlanned = true },
                        onPlannedClick: { pt in plannedToEdit = pt }
                    )
                case .history:
                    HistoryTabView(
                        store: store,
                        activeSection: $activeHistorySection,
                        onAddPlanned: { showAddPlanned = true },
                        onEditPlanned: { pt in plannedToEdit = pt }
                    )
                case .analytics:
                    AnalyticsTabView(store: store)
                case .profile:
                    ProfileTabView(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if showAddChoiceMenu {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.25)) {
                            showAddChoiceMenu = false
                        }
                    }

                VStack(alignment: .trailing, spacing: 10) {
                    Spacer()
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 6) {
                            choiceRow(icon: "plus.circle.fill", title: "Add Transaction") {
                                showAddChoiceMenu = false
                                prefillCategory = ""
                                showAddExpense = true
                            }
                            choiceRow(icon: "person.2.fill", title: "Add Debt / Due") {
                                showAddChoiceMenu = false
                                showAddDebtDue = true
                            }
                            choiceRow(icon: "arrow.left.arrow.right", title: "Transfer Funds") {
                                showAddChoiceMenu = false
                                showTransfer = true
                            }
                        }
                        .padding(10)
                        .frame(width: 210)
                        .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(palette.textSecondary.opacity(0.15), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.2), radius: 14, x: 0, y: 8)
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 76)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .bottomTrailing)))
            }

            FloatingTabBar(currentTab: $currentTab, showAddChoiceMenu: $showAddChoiceMenu)
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showAddExpense) {
            AddExpenseSheet(
                initialCategory: prefillCategory,
                existingCategories: store.existingCategories,
                accounts: store.accounts,
                currency: store.currencySymbol
            ) { amt, desc, cat, type, accId, tags in
                store.addExpense(
                    amount: amt,
                    description: desc,
                    category: cat,
                    type: type,
                    accountId: accId,
                    tags: tags
                )
            }
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showAddAccount) {
            AddAccountSheet(currency: store.currencySymbol) { name, bal, colorHex, icon, includeInBalance in
                store.addAccount(
                    name: name,
                    startingBalance: bal,
                    colorHex: colorHex,
                    icon: icon,
                    includeInBalance: includeInBalance
                )
            }
            .environment(\.appPalette, palette)
        }
        .sheet(item: $accountToEdit) { acc in
            AddAccountSheet(
                accountToEdit: acc,
                currency: store.currencySymbol,
                onConfirm: { name, bal, colorHex, icon, includeInBalance in
                    var updated = acc
                    updated.name = name
                    updated.balance = bal
                    updated.colorHex = colorHex
                    updated.icon = icon
                    updated.includeInBalance = includeInBalance
                    store.updateAccount(updated)
                },
                onDelete: {
                    accountPendingDelete = acc
                }
            )
            .environment(\.appPalette, palette)
        }
        .sheet(item: $viewedAccount) { acc in
            let latestAcc = store.accounts.first(where: { $0.id == acc.id }) ?? acc
            AccountDetailsSheet(
                account: latestAcc,
                allExpenses: store.expenses,
                currency: store.currencySymbol,
                onEditAccount: { accountToEdit = latestAcc },
                onDeleteTransaction: { id in store.deleteExpense(id: id) }
            )
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showAllAccounts) {
            AllAccountsSheet(
                accounts: store.accounts,
                hideBalance: store.hideBalance,
                currency: store.currencySymbol,
                onAccountClick: { acc in viewedAccount = acc },
                onAddAccountClick: { showAddAccount = true }
            )
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showTransfer) {
            TransferSheet(accounts: store.accounts, currency: store.currencySymbol) { from, to, amt, desc in
                store.addExpense(
                    amount: amt,
                    description: desc,
                    category: "Transfer",
                    type: "TRANSFER",
                    accountId: from,
                    toAccountId: to
                )
            }
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showAddDebtDue) {
            AddDebtDueSheet(accounts: store.accounts, currency: store.currencySymbol) { person, amt, desc, type, dueDate, accId, addNow in
                store.addDebtDue(
                    personName: person,
                    amount: amt,
                    description: desc,
                    type: type,
                    dueDate: dueDate,
                    accountId: accId,
                    addToAccountNow: addNow
                )
            }
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showAddPlanned) {
            AddPlannedTransactionSheet(
                accounts: store.accounts,
                existingCategories: store.existingCategories,
                currency: store.currencySymbol
            ) { title, amt, cat, type, accId, start, intervalType, intervalN, oneTime, desc in
                store.addPlannedTransaction(
                    title: title,
                    amount: amt,
                    category: cat,
                    type: type,
                    accountId: accId,
                    startDate: start,
                    intervalType: intervalType,
                    intervalN: intervalN,
                    oneTime: oneTime,
                    description: desc
                )
            }
            .environment(\.appPalette, palette)
        }
        .sheet(item: $plannedToEdit) { pt in
            AddPlannedTransactionSheet(
                plannedToEdit: pt,
                accounts: store.accounts,
                existingCategories: store.existingCategories,
                currency: store.currencySymbol,
                onConfirm: { title, amt, cat, type, accId, start, intervalType, intervalN, oneTime, desc in
                    var updated = pt
                    updated.title = title
                    updated.amount = amt
                    updated.category = cat
                    updated.type = type
                    updated.accountId = accId
                    updated.startDate = start
                    updated.intervalType = intervalType
                    updated.intervalN = intervalN
                    updated.oneTime = oneTime
                    updated.description = desc
                    store.updatePlannedTransaction(updated)
                },
                onDelete: {
                    store.deletePlannedTransaction(pt)
                }
            )
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showEditBudget) {
            EditBudgetSheet(store: store)
                .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsSheet(store: store)
                .environment(\.appPalette, palette)
        }
        .alert("Delete Account", isPresented: Binding(
            get: { accountPendingDelete != nil },
            set: { if !$0 { accountPendingDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { accountPendingDelete = nil }
            Button("Delete", role: .destructive) {
                if let acc = accountPendingDelete {
                    store.deleteAccount(acc)
                }
                accountPendingDelete = nil
            }
        } message: {
            Text("Are you sure you want to delete '\(accountPendingDelete?.name ?? "")'?")
        }
    }

    private func choiceRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(AppThemePalette.primaryAccent.opacity(0.15))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(AppThemePalette.primaryAccent)
                    )
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
