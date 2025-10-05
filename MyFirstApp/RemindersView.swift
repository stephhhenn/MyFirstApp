// RemindersView.swift
import SwiftUI

struct RemindersView: View {
    @StateObject private var store = ReminderStore()

    var body: some View {
        NavigationStack {
            Group {
                if store.reminders.isEmpty {
                    ContentUnavailableView(
                        "No Reminders",
                        systemImage: "bell.slash",
                        description: Text("Scheduled reminders will appear here. Pull to refresh after scheduling.")
                    )
                } else {
                    List {
                        ForEach(store.reminders) { reminder in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(reminder.title)
                                        .font(.headline)
                                    Text(reminder.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    store.delete(id: reminder.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .onDelete(perform: store.delete)
                    }
                    .animation(.default, value: store.reminders)
                }
            }
            .navigationTitle("Reminders")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Clear the app icon badge manually.
                    Button("Clear Badge") {
                        NotificationManager.shared.clearBadge()
                    }

                    if !store.reminders.isEmpty {
                        Button("Clear All") {
                            store.clearAll()
                        }
                    }
                }
            }
            .task {
                await store.load()
            }
            .refreshable {
                await store.load()
            }
        }
    }
}

#Preview {
    RemindersView()
}

