// Reminder.swift
import Foundation
import UserNotifications

struct Reminder: Identifiable, Equatable {
    let id: String
    let title: String
    let date: Date
}

extension Reminder {
    init?(request: UNNotificationRequest) {
        // Extract a future trigger date for pending requests.
        guard let trigger = request.trigger else { return nil }

        let date: Date?
        if let calendarTrigger = trigger as? UNCalendarNotificationTrigger {
            date = calendarTrigger.nextTriggerDate()
        } else if let timeTrigger = trigger as? UNTimeIntervalNotificationTrigger {
            date = timeTrigger.nextTriggerDate()
        } else {
            date = nil
        }

        guard let date else { return nil }

        self.id = request.identifier
        let title = request.content.title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.title = title.isEmpty ? "Reminder" : title
        self.date = date
    }
}
