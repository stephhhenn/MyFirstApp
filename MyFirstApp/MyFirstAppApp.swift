//
//  RemindMeApp.swift
//  RemindMe
//
//  Created by Stephen Torroba on 05/10/2025.
//

import SwiftUI
import UserNotifications

@main
struct RemindMeApp: App {
    // Hook a UIKit app delegate to set the notification center delegate.
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            TabView {
                ContentView()
                    .tabItem {
                        Label("Create", systemImage: "square.and.pencil")
                    }

                RemindersView()
                    .tabItem {
                        Label("Reminders", systemImage: "list.bullet")
                    }
            }
        }
    }
}

// MARK: - AppDelegate for notification delegate wiring
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {

        // Set the notification center delegate so notifications can show while app is foregrounded.
        UNUserNotificationCenter.current().delegate = self

        // Optionally request permission on launch.
        Task {
            _ = await NotificationManager.shared.requestAuthorization()
        }

        return true
    }

    // Show banner/sound even when the app is in the foreground.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }
}
