import Foundation
import UserNotifications

public enum NotificationService {
    public static func requestPermissionAndScheduleReminders() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            scheduleDailyReminders()
        }
    }

    public static func scheduleDailyReminders() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily_morning_summary", "daily_evening_reminder"])

        // 8:30 AM Morning Check-in
        var morningComponents = DateComponents()
        morningComponents.hour = 8
        morningComponents.minute = 30
        let morningContent = UNMutableNotificationContent()
        morningContent.title = "Morning Budget Check"
        morningContent.body = "Start your day mindful of your spending targets in Expense Tracker."
        morningContent.sound = .default

        let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningComponents, repeats: true)
        let morningRequest = UNNotificationRequest(identifier: "daily_morning_summary", content: morningContent, trigger: morningTrigger)
        center.add(morningRequest)

        // 11:00 PM Evening Log Reminder
        var eveningComponents = DateComponents()
        eveningComponents.hour = 23
        eveningComponents.minute = 0
        let eveningContent = UNMutableNotificationContent()
        eveningContent.title = "Daily Expense Check-in"
        eveningContent.body = "Don't forget to log today's expenses and keep your ledger up to date."
        eveningContent.sound = .default

        let eveningTrigger = UNCalendarNotificationTrigger(dateMatching: eveningComponents, repeats: true)
        let eveningRequest = UNNotificationRequest(identifier: "daily_evening_reminder", content: eveningContent, trigger: eveningTrigger)
        center.add(eveningRequest)
    }

    public static func triggerLiveNotification(title: String, message: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
