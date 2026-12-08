import SwiftUI
import ExpenseTrackerCore

@main
struct ExpenseTrackerIOSApp: App {
    @StateObject private var store: ExpenseTrackerStore
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let dbURL = ExpenseTrackerStore.defaultDatabaseURL()
        let database: LocalDatabase
        do {
            database = try LocalDatabase(databaseURL: dbURL)
        } catch {
            let fallbackURL = FileManager.default.temporaryDirectory.appendingPathComponent("expense_tracker_fallback.sqlite")
            database = try! LocalDatabase(databaseURL: fallbackURL)
        }

        let createdStore = ExpenseTrackerStore(database: database) { title, message in
            NotificationService.triggerLiveNotification(title: title, message: message)
        }
        _store = StateObject(wrappedValue: createdStore)
    }

    var body: some Scene {
        let palette: AppThemePalette = store.themeSelection == "Dark" ? .dark : .light

        WindowGroup {
            Group {
                if store.isFirstLaunch {
                    OnboardingView(store: store) {
                        if !store.biometricsEnabled {
                            store.authenticate()
                        }
                    }
                } else if store.biometricsEnabled && !store.isAuthenticated {
                    AuthView {
                        store.authenticate()
                    }
                } else {
                    MainContainerView(store: store)
                }
            }
            .environment(\.appPalette, palette)
            .preferredColorScheme(palette.isDark ? .dark : .light)
            .onAppear {
                if !store.isFirstLaunch {
                    NotificationService.requestPermissionAndScheduleReminders()
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    store.processDueIncomeTransactions()
                } else if newPhase == .background {
                    store.lockSession()
                }
            }
        }
    }
}
