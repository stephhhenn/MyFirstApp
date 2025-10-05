// ReminderStore.swift
import Foundation
import Combine

@MainActor
final class ReminderStore: ObservableObject {
    @Published private(set) var reminders: [Reminder] = []

    func load() async {
        let requests = await NotificationManager.shared.pendingRequests()
        let mapped = requests.compactMap(Reminder.init(request:))
        reminders = mapped.sorted(by: { $0.date < $1.date })
    }

    func delete(at offsets: IndexSet) {
        let ids = offsets.map { reminders[$0].id }
        ids.forEach { NotificationManager.shared.cancel(identifier: $0) }

        // Remove in descending order to keep indices valid.
        for index in offsets.sorted(by: >) {
            reminders.remove(at: index)
        }
    }

    func delete(id: String) {
        if let idx = reminders.firstIndex(where: { $0.id == id }) {
            NotificationManager.shared.cancel(identifier: id)
            reminders.remove(at: idx)
        }
    }

    func clearAll() {
        NotificationManager.shared.cancelAll()
        reminders.removeAll()
    }
}
