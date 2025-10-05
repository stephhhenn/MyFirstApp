// NotificationManager.swift
import Foundation
import UserNotifications
import UIKit

final class NotificationManager {

    static let shared = NotificationManager()
    private init() {}

    enum NotificationError: Error {
        case authorizationDenied
        case dateInPast
    }

    // Request notification authorization (alerts, sounds, badges).
    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    continuation.resume(returning: granted)
                }
        }
    }

    // Fetch current notification settings (authorization status, etc.)
    func getNotificationSettings() async -> UNNotificationSettings? {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                continuation.resume(returning: settings)
            }
        }
    }

    // Fetch all pending notification requests scheduled by this app.
    func pendingRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                continuation.resume(returning: requests)
            }
        }
    }

    // Schedule a one-time local notification for a specific Date.
    @discardableResult
    func schedule(title: String, date: Date) async throws -> String {
        guard date > Date() else {
            throw NotificationError.dateInPast
        }

        let status = await getNotificationSettings()?.authorizationStatus ?? .notDetermined
        guard status == .authorized || status == .provisional || status == .ephemeral else {
            throw NotificationError.authorizationDenied
        }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = "Reminder: \(title)"
        content.sound = .default
        content.badge = NSNumber(value: 1)

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let identifier = UUID().uuidString
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try await add(request)
        return identifier
    }

    // Cancel a specific pending notification.
    func cancel(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    // Cancel all pending notifications scheduled by this app.
    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // Open the app’s notification settings.
    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // Manually clear the app icon badge, optionally removing delivered notifications.
    func clearBadge(removeDeliveredNotifications: Bool = false) {
        if #available(iOS 17.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(0, withCompletionHandler: nil)
        } else {
            // Reset the badge on the app icon for iOS versions prior to 17.
            setBadgeCountPreiOS17(0)
        }

        // Optionally also clear delivered notifications so Notification Center matches.
        if removeDeliveredNotifications {
            UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        }
    }

    // Bridge the completion-handler API to async/await.
    private func add(_ request: UNNotificationRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            UNUserNotificationCenter.current().add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }
}

// Helper for pre–iOS 17 to avoid using deprecated API on iOS 17+.
@available(iOS, introduced: 2.0, deprecated: 17.0, message: "Use UNUserNotificationCenter.setBadgeCount on iOS 17+")
private func setBadgeCountPreiOS17(_ count: Int) {
    if #available(iOS 17.0, *) {
        // Intentionally no-op here; caller should use setBadgeCount on iOS 17+.
        return
    } else {
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = count
        }
    }
}
