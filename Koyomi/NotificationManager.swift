//
//  NotificationManager.swift
//  Koyomi
//
//  Created by Noémie Hungerbühler on 27.11.2026.
//

import Foundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    // asks user for notification permission
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    // rebuilds the next 30 days of daily reminders based on current preferences and cycle phase
    func syncNotifications(with preferences: UserPreferences) {
        center.removeAllPendingNotificationRequests()

        guard preferences.notificationsEnabled else { return }

        let calendar = Calendar.current
        let now = Date()
        let timeComponents = calendar.dateComponents([.hour, .minute], from: preferences.reminderTime)
        let hour = timeComponents.hour ?? 21
        let minute = timeComponents.minute ?? 0

        for dayOffset in 0..<30 {
            guard
                let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: now),
                let triggerDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: targetDay),
                triggerDate > now
            else {
                continue
            }

            let info = preferences.cycleInfo(for: triggerDate)
            let bodyText: String

            switch info.phase {
            case .activePill:
                bodyText = "Coucou, t’as pris ton médicament anti-bébé?"
            case .pauseWeek:
                bodyText = "Repose-toi et mange du chocolat!"
            case .beforePack:
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = "Koyomi"
            content.body = bodyText
            content.sound = .default

            let triggerComponents = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: triggerDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)

            let request = UNNotificationRequest(
                identifier: "koyomi.dailyReminder.\(dayOffset)",
                content: content,
                trigger: trigger
            )

            center.add(request)
        }
    }

    // allows notifications to appear as banners even while Koyomi is open in the foreground
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
