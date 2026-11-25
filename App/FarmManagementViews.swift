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

struct FarmDestinationPicker: View {
    @Environment(FarmStore.self) private var store
    @Binding var farmID: UUID
    @Binding var roomID: UUID?
    var body: some View {
        Picker("Farm", selection: $farmID) {
            ForEach(store.herd.farms) { farm in Text(farm.name).tag(farm.id) }
        }.onChange(of: farmID) { _, _ in roomID = nil }
        Picker("Room", selection: $roomID) {
            Text("Unassigned").tag(nil as UUID?)
            ForEach(store.herd.farm(id: farmID)?.rooms ?? []) { room in Text(room.name).tag(Optional(room.id)) }
        }
    }
}
struct FarmListView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var add = false
    var body: some View {
        List {
            Section("Your farms") {
                ForEach(store.herd.farms) { farm in
                    NavigationLink { FarmDetailView(farmID: farm.id) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(farm.name).font(.headline)
                            Text(farm.region + " · " + farm.country).font(.subheadline).foregroundStyle(.secondary)
                            Text("\(store.herd.animals(in: farm.id).count) animals · \(farm.rooms.count) rooms").font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical, 4)
                    }
                }
            }
        }.navigationTitle(language.text("Farms", "Mashamba"))
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Add farm", systemImage: "plus") } } }
            .sheet(isPresented: $add) { NavigationStack { FarmForm() } }
    }
}
struct FarmForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let existing: Farm?
    @State private var name: String
    @State private var type: String
    @State private var country: String
    @State private var region: String
    @State private var location: String
    @State private var employees: String
    @State private var hasManager: Bool
    @State private var managerName: String
    @State private var managerPhone: String
    @State private var error: String?
    init(existing: Farm? = nil) {
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _type = State(initialValue: existing?.type ?? "Pig farming")
        _country = State(initialValue: existing?.country ?? "Tanzania")
        _region = State(initialValue: existing?.region ?? "")
        _location = State(initialValue: existing?.location ?? "")
        _employees = State(initialValue: existing.map { String($0.employees) } ?? "0")
        _hasManager = State(initialValue: existing?.managerName != nil || existing?.managerPhone != nil)
        _managerName = State(initialValue: existing?.managerName ?? "")
        _managerPhone = State(initialValue: existing?.managerPhone ?? "")
    }
    var body: some View {
        Form {
            Section("Farm details") {
                TextField("Farm name", text: $name)
                TextField("Farm type", text: $type)
                TextField("Country", text: $country)
                TextField("Region", text: $region)
                TextField("Location", text: $location)
                TextField("Number of employees", text: $employees).keyboardType(.numberPad)
            }
            Section("Farm manager") {
                Toggle("Has farm manager", isOn: $hasManager)
                if hasManager {
                    TextField("Manager name", text: $managerName)
                    TextField("Manager phone", text: $managerPhone).keyboardType(.phonePad)
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(existing == nil ? "Add farm" : "Edit farm").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            guard let count = Int(employees.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidFarm }
            if hasManager && managerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                error = "Enter the farm manager's name."
                return
            }
            let farm = Farm(id: existing?.id ?? UUID(), name: name, type: type, country: country, region: region, location: location, employees: count, managerName: hasManager ? managerName : nil, managerPhone: hasManager ? managerPhone : nil)
            if existing == nil { try store.addFarm(farm) } else { try store.updateFarm(farm) }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct FarmDetailView: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var edit = false
    @State private var addRoom = false
    var body: some View {
        if let farm = store.herd.farm(id: farmID) {
            List {
                Section("Farm details") {
                    LabeledContent("Farm type", value: farm.type)
                    LabeledContent("Country", value: farm.country)
                    LabeledContent("Region", value: farm.region)
                    LabeledContent("Location", value: farm.location)
                    LabeledContent("Employees", value: farm.employees.formatted())
                    LabeledContent("Manager", value: farm.managerName ?? "Not recorded")
                    if let phone = farm.managerPhone { LabeledContent("Manager phone", value: phone) }
                }
                Section("Farm rooms") {
                    ForEach(farm.rooms) { room in
                        NavigationLink { FarmAnimalsView(farmID: farmID, roomID: room.id, title: room.name) } label: {
                            LabeledContent(room.name, value: store.herd.animals(in: farmID, roomID: room.id).count.formatted())
                        }
                    }
                    NavigationLink { FarmAnimalsView(farmID: farmID, roomID: nil, title: "Unassigned animals") } label: {
                        LabeledContent("Unassigned animals", value: store.herd.animals(in: farmID, roomID: nil).count.formatted())
                    }
                    Button { addRoom = true } label: { Label("Add room", systemImage: "plus.circle") }
                }
                Section("Farm tasks") {
                    NavigationLink { FarmRemindersView(farmID: farmID) } label: { Label("Farm reminders", systemImage: "bell") }
                }
                Section("Finances") {
                    NavigationLink { FarmCostsView(farmID: farmID) } label: { Label("Purchases and expenses", systemImage: "cart") }
                    NavigationLink { FarmFinanceView(farmID: farmID) } label: { Label("Financial summary", systemImage: "chart.bar.xaxis") }
                }
                Section("Reports") {
                    NavigationLink { FarmAnimalsView(farmID: farmID, roomID: nil, title: "All farm animals", allRooms: true) } label: {
                        LabeledContent("All animals", value: store.herd.animals(in: farmID).count.formatted())
                    }
                    NavigationLink { FarmReportView(farmID: farmID) } label: { Label("Farm statistics", systemImage: "chart.bar") }
                }
            }.navigationTitle(farm.name)
                .toolbar { ToolbarItem(placement: .primaryAction) { Button("Edit") { edit = true } } }
                .sheet(isPresented: $edit) { NavigationStack { FarmForm(existing: farm) } }
                .sheet(isPresented: $addRoom) { NavigationStack { RoomForm(farmID: farmID) } }
        } else { ContentUnavailableView("Farm not found", systemImage: "house") }
    }
}
struct RoomForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let farmID: UUID
    @State private var name = ""
    @State private var error: String?
    var body: some View {
        Form {
            TextField("Room name or number", text: $name)
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("Add room").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
    }
    private func save() {
        do { try store.addRoom(farmID: farmID, name: name); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct FarmAnimalsView: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    let roomID: UUID?
    let title: String
    var allRooms = false
    private var animals: [Pig] {
        allRooms ? store.herd.animals(in: farmID) : store.herd.animals(in: farmID, roomID: roomID)
    }
    var body: some View {
        List {
            if animals.isEmpty { ContentUnavailableView("No animals", systemImage: "tag", description: Text("Register or move an animal to this location.")) }
            ForEach(animals) { pig in
                NavigationLink { PigDetail(id: pig.id) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pig.tag).font(.headline)
                        Text(pig.breed).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
        }.navigationTitle(title)
    }
}
struct FarmReportView: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    var body: some View {
        let stats = store.herd.statistics(for: farmID)
        List {
            Section("Registered animals") {
                LabeledContent("Total registered", value: stats.animals.formatted())
                LabeledContent("Active", value: stats.active.formatted())
                LabeledContent("Sold", value: stats.sold.formatted())
                LabeledContent("Deceased", value: stats.deceased.formatted())
                LabeledContent("Active female", value: stats.female.formatted())
                LabeledContent("Active male", value: stats.male.formatted())
                LabeledContent("Assigned to rooms", value: stats.assignedToRoom.formatted())
                LabeledContent("Unassigned", value: (stats.active - stats.assignedToRoom).formatted())
            }
            Section("Recorded activities") {
                LabeledContent("Vaccinations", value: stats.vaccinationRecords.formatted())
                LabeledContent("Medications", value: stats.medicationRecords.formatted())
                LabeledContent("Dewormings", value: stats.dewormingRecords.formatted())
                LabeledContent("Health checks", value: stats.healthChecks.formatted())
                LabeledContent("Reproduction records", value: stats.reproductionRecords.formatted())
            }
            Section("Sales and mortality") {
                LabeledContent("Recorded sales (TZS)", value: stats.totalSalesTZS.formatted())
                NavigationLink { FarmDispositionHistory(farmID: farmID, status: .sold) } label: { Text("Sales records") }
                NavigationLink { FarmDispositionHistory(farmID: farmID, status: .deceased) } label: { Text("Death records") }
            }
            Section { Text("Counts are based on the current or last assigned farm. Sales are recorded gross receipts, not profit. Mortality rates are not calculated. Purchases and other expenses are available in the financial summary.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Farm statistics")
    }
}
struct AnimalMovementForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var farmID: UUID
    @State private var roomID: UUID?
    @State private var date = Date.now
    @State private var error: String?
    init(pig: Pig) {
        self.pig = pig
        _farmID = State(initialValue: pig.assignedFarmID)
        _roomID = State(initialValue: pig.roomID)
    }
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                LabeledContent("Current farm", value: store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown")
                DatePicker("Movement date", selection: $date, in: Calendar.current.startOfDay(for: pig.movements.last?.date ?? pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section("Destination") { FarmDestinationPicker(farmID: $farmID, roomID: $roomID) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("Move animal").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
    }
    private func save() {
        do { try store.moveAnimal(pig.id, farmID: farmID, roomID: roomID, date: date); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct AnimalMovementHistory: View {
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    private func destination(farmID: UUID, roomID: UUID?) -> String {
        guard let farm = store.herd.farm(id: farmID) else { return "Unknown farm" }
        let room = farm.rooms.first(where: { $0.id == roomID })?.name ?? "Unassigned"
        return farm.name + " · " + room
    }
    var body: some View {
        List {
            if let pig = store.herd.pigs.first(where: { $0.id == pigID }) {
                ForEach(Array(pig.movements.reversed())) { move in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(move.date, style: .date).font(.headline)
                        LabeledContent("From", value: destination(farmID: move.fromFarmID, roomID: move.fromRoomID))
                        LabeledContent("To", value: destination(farmID: move.toFarmID, roomID: move.toRoomID))
                    }.font(.subheadline)
                }
            }
        }.navigationTitle("Movement history")
    }
}


