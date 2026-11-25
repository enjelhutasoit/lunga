import SwiftUI
import Charts
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import VisionKit
import AVFoundation
import Observation
import UniformTypeIdentifiers
import UserNotifications

@MainActor enum FarmReminderNotifications {
    private static let prefix = "pigfarm.reminder."
    static func cancel(id: UUID) {
        let identifiers = [prefix + id.uuidString]
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: identifiers)
    }

    // Refresh only app-owned reminder requests. Never request permission implicitly.
    static func refresh(herd: Herd, requestPermission: Bool) async throws -> String {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            guard requestPermission else { return "Notifications not enabled. In-app reminders still work." }
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                return "Notifications denied. In-app reminders still work."
            }
        case .denied:
            return "Notifications disabled in iOS Settings. In-app reminders still work."
        case .authorized, .provisional, .ephemeral:
            break
        @unknown default:
            return "Notifications unavailable. In-app reminders still work."
        }

        let existing = await center.pendingNotificationRequests()
        let desired = herd.pendingReminders()
        let desiredIDs = Set(desired.map { prefix + $0.id.uuidString })
        let stale = existing.filter { $0.identifier.hasPrefix(prefix) && !desiredIDs.contains($0.identifier) }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: stale)
        let existingIDs = Set(existing.map(\.identifier))
        var scheduled = 0
        for reminder in desired {
            let interval = reminder.due.timeIntervalSinceNow
            guard interval > 0 else { continue }
            let id = prefix + reminder.id.uuidString
            if !existingIDs.contains(id) {
                let content = UNMutableNotificationContent()
                content.title = "PigFarm reminder"
                content.body = "A farm task is due. Open PigFarm to view it."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, interval), repeats: false)
                try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            }
            scheduled += 1
        }
        return "\(scheduled) upcoming reminder(s) scheduled. Open reminders again to refresh the next 32."
    }
}

struct FarmRemindersView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let farmID: UUID?
    @State private var add = false
    @State private var syncing = false
    @State private var status = ""
    @State private var error: String?
    @State private var removing: UUID?
    private var records: [FarmReminder] {
        store.herd.reminders.filter { farmID == nil || $0.farmID == farmID }
            .sorted { $0.due < $1.due }
    }
    var body: some View {
        List {
            Section(language.text("Notifications", "Arifa")) {
                Button("Enable or refresh notifications") { refresh(requestPermission: true) }
                    .disabled(syncing || store.loadWarning != nil)
                if syncing { ProgressView() }
                if !status.isEmpty { Text(status).font(.caption).foregroundStyle(.secondary) }
                Text("Local notifications are optional. The next 32 future incomplete reminders across all farms are scheduled; open this screen to refresh. Delivery depends on iOS settings.").font(.caption).foregroundStyle(.secondary)
            }
            Section(language.text("Pending and overdue", "Zinazosubiri na zilizochelewa")) {
                if records.allSatisfy(\.completed) { Text(language.text("No pending tasks", "Hakuna kazi zinazosubiri")).foregroundStyle(.secondary) }
                ForEach(records.filter { !$0.completed }) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        reminderLabel(item)
                        Button(language.text("Mark complete", "Weka kuwa imekamilika")) {
                            mutate { try store.completeReminder(id: item.id) }
                        }.buttonStyle(.borderless).disabled(syncing)
                        Button(language.text("Remove", "Ondoa"), role: .destructive) { removing = item.id }.buttonStyle(.borderless).disabled(syncing)
                    }.padding(.vertical, 4)
                }
            }
            Section(language.text("Completed", "Zilizokamilika")) {
                if !records.contains(where: \.completed) { Text(language.text("No completed tasks", "Hakuna kazi zilizokamilika")).foregroundStyle(.secondary) }
                ForEach(records.filter(\.completed)) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        reminderLabel(item)
                        Button(language.text("Remove", "Ondoa"), role: .destructive) { removing = item.id }.buttonStyle(.borderless).disabled(syncing)
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Farm reminders", "Vikumbusho vya shamba")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Add reminder", systemImage: "plus") }.disabled(syncing) } }
            .sheet(isPresented: $add, onDismiss: { refresh(requestPermission: false) }) {
                NavigationStack { FarmReminderForm(initialFarmID: farmID ?? Farm.demo.id) }
            }
            .onAppear { refresh(requestPermission: false) }
            .confirmationDialog("Remove this reminder?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { id in
                Button(language.text("Remove", "Ondoa"), role: .destructive) { mutate { try store.removeReminder(id: id) }; removing = nil }
                Button(language.text("Cancel", "Ghairi"), role: .cancel) { removing = nil }
            }
    }
    private func reminderLabel(_ item: FarmReminder) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(item.title).font(.headline)
            Text(store.herd.farm(id: item.farmID)?.name ?? "Unknown farm").font(.subheadline)
            Text(item.due.formatted(date: .abbreviated, time: .shortened)).font(.caption)
            if !item.completed && item.due <= .now { Text(language.text("Overdue", "Imechelewa")).font(.caption).foregroundStyle(.red) }
        }
    }
    private func mutate(_ action: () throws -> Void) {
        do { try action(); error = nil; refresh(requestPermission: false) }
        catch { self.error = error.localizedDescription }
    }
    private func refresh(requestPermission: Bool) {
        guard !syncing, store.loadWarning == nil else { return }
        syncing = true
        Task { @MainActor in
            defer { syncing = false }
            do {
                status = try await FarmReminderNotifications.refresh(herd: store.herd, requestPermission: requestPermission)
            } catch { status = "Notification scheduling failed. In-app reminders are retained."; self.error = error.localizedDescription }
        }
    }
}

struct FarmReminderForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var farmID: UUID
    @State private var title = ""
    @State private var due = Date.now.addingTimeInterval(3600)
    @State private var error: String?
    init(initialFarmID: UUID) { _farmID = State(initialValue: initialFarmID) }
    var body: some View {
        Form {
            Picker(language.text("Farm", "Shamba"), selection: $farmID) {
                ForEach(store.herd.farms) { farm in Text(farm.name).tag(farm.id) }
            }
            TextField(language.text("Task title", "Jina la kazi"), text: $title)
            DatePicker(language.text("Due date and time", "Tarehe na saa ya mwisho"), selection: $due, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Choose your own task date. The app does not calculate veterinary schedules.").font(.caption).foregroundStyle(.secondary) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("New reminder", "Kikumbusho kipya")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Hifadhi")) {
                        do { try store.addReminder(FarmReminder(farmID: farmID, title: title, due: due)); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
    }
}
