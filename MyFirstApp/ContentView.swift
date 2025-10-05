import SwiftUI
import UserNotifications

struct ContentView: View {
    // MARK: - State
    @State private var title: String = ""
    @State private var reminderDate: Date = Calendar.current.date(byAdding: .minute, value: 5, to: Date()) ?? Date().addingTimeInterval(300)
    @State private var isScheduling: Bool = false

    @State private var showAlert: Bool = false
    @State private var alertTitle: String = ""
    @State private var alertMessage: String = ""

    @State private var authorizationStatus: UNAuthorizationStatus = .notDetermined

    @FocusState private var focusedField: Field?
    private enum Field { case title }

    // MARK: - UI
    var body: some View {
        NavigationStack {
            Form {
                Section("Reminder") {
                    TextField("What should we remind you about?", text: $title)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.done)

                    DatePicker(
                        "When",
                        selection: $reminderDate,
                        in: Date()...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section("Remind!") {
                    Button {
                        scheduleReminder()
                    } label: {
                        if isScheduling {
                            ProgressView().progressViewStyle(.circular)
                        } else {
                            Text("Schedule Reminder")
                        }
                    }
                    .disabled(isScheduling || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("Status") {
                    switch authorizationStatus {
                    case .authorized, .provisional, .ephemeral:
                        Label("Notifications enabled", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    case .denied:
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Notifications are turned off", systemImage: "xmark.octagon.fill")
                                .foregroundStyle(.red)
                            Button("Open Settings") {
                                NotificationManager.shared.openSettings()
                            }
                        }
                    case .notDetermined:
                        Button("Enable Notifications") {
                            Task { await requestPermission() }
                        }
                    @unknown default:
                        Text("Unknown notification status")
                    }
                }

                Section {
                    Text("This app schedules a one-time reminder at the date and time you choose. You’ll get a local notification on your device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("RemindMe")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
            .onAppear {
                Task { await refreshAuthorizationStatus() }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }

    // MARK: - Actions
    private func requestPermission() async {
        let granted = await NotificationManager.shared.requestAuthorization()
        await refreshAuthorizationStatus()
        if !granted {
            presentAlert(title: "Permission Needed",
                         message: "Please enable notifications in Settings to receive reminders.")
        }
    }

    private func refreshAuthorizationStatus() async {
        if let settings = await NotificationManager.shared.getNotificationSettings() {
            authorizationStatus = settings.authorizationStatus
        } else {
            authorizationStatus = .notDetermined
        }
    }

    private func scheduleReminder() {
        focusedField = nil
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            presentAlert(title: "Missing Title", message: "Please enter what you want to be reminded about.")
            return
        }

        // Ensure the selected date is at least a few seconds in the future.
        let minimumDate = Date().addingTimeInterval(5)
        guard reminderDate >= minimumDate else {
            presentAlert(title: "Invalid Time", message: "Please choose a time in the future.")
            return
        }

        isScheduling = true
        Task {
            // Ensure we have permission
            if authorizationStatus == .notDetermined {
                let granted = await NotificationManager.shared.requestAuthorization()
                await refreshAuthorizationStatus()
                if !granted {
                    await MainActor.run {
                        isScheduling = false
                        presentAlert(title: "Permission Needed",
                                     message: "Please enable notifications in Settings to receive reminders.")
                    }
                    return
                }
            } else if authorizationStatus == .denied {
                await MainActor.run {
                    isScheduling = false
                    presentAlert(title: "Notifications Disabled",
                                 message: "Please enable notifications in Settings to receive reminders.")
                }
                return
            }

            do {
                _ = try await NotificationManager.shared.schedule(title: trimmed, date: reminderDate)
                await MainActor.run {
                    isScheduling = false
                    presentAlert(title: "Scheduled",
                                 message: "We’ll remind you about \"\(trimmed)\" on \(reminderDate.formatted(date: .abbreviated, time: .shortened)).")
                    title = ""
                    // Keep the date as chosen; user can adjust as needed.
                }
            } catch NotificationManager.NotificationError.dateInPast {
                await MainActor.run {
                    isScheduling = false
                    presentAlert(title: "Invalid Time",
                                 message: "Please choose a time in the future.")
                }
            } catch NotificationManager.NotificationError.authorizationDenied {
                await MainActor.run {
                    isScheduling = false
                    presentAlert(title: "Notifications Disabled",
                                 message: "Please enable notifications in Settings to receive reminders.")
                }
            } catch {
                await MainActor.run {
                    isScheduling = false
                    presentAlert(title: "Error",
                                 message: "Could not schedule your reminder. Please try again.")
                }
            }
        }
    }

    private func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}
