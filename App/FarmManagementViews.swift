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
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Binding var farmID: UUID
    @Binding var roomID: UUID?
    var body: some View {
        Picker(language.text("Farm", "Shamba"), selection: $farmID) {
            ForEach(store.herd.farms) { farm in Text(farm.name).tag(farm.id) }
        }.onChange(of: farmID) { _, _ in roomID = nil }
        Picker(language.text("Room", "Chumba"), selection: $roomID) {
            Text(language.text("Unassigned", "Haijapangiwa")).tag(nil as UUID?)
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
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Farms", "Mashamba")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label(language.text("Add farm", "Ongeza shamba"), systemImage: "plus") } } }
            .sheet(isPresented: $add) { NavigationStack { FarmForm() } }
    }
}
struct FarmForm: View {
    @Environment(\.demoLanguage) private var language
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
            Section(language.text("Farm details", "Taarifa za shamba")) {
                TextField(language.text("Farm name", "Jina la shamba"), text: $name)
                TextField(language.text("Farm type", "Aina ya shamba"), text: $type)
                TextField(language.text("Country", "Nchi"), text: $country)
                TextField(language.text("Region", "Mkoa"), text: $region)
                TextField(language.text("Location", "Mahali"), text: $location)
                TextField("Number of employees", text: $employees).keyboardType(.numberPad)
            }
            Section(language.text("Farm manager", "Msimamizi wa shamba")) {
                Toggle("Has farm manager", isOn: $hasManager)
                if hasManager {
                    TextField(language.text("Manager name", "Jina la msimamizi"), text: $managerName)
                    TextField(language.text("Manager phone", "Simu ya msimamizi"), text: $managerPhone).keyboardType(.phonePad)
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(existing == nil ? "Add farm" : "Edit farm").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) }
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
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var edit = false
    @State private var addRoom = false
    var body: some View {
        if let farm = store.herd.farm(id: farmID) {
            List {
                Section(language.text("Farm details", "Taarifa za shamba")) {
                    LabeledContent(language.text("Farm type", "Aina ya shamba"), value: farm.type)
                    LabeledContent(language.text("Country", "Nchi"), value: farm.country)
                    LabeledContent(language.text("Region", "Mkoa"), value: farm.region)
                    LabeledContent(language.text("Location", "Mahali"), value: farm.location)
                    LabeledContent(language.text("Employees", "Wafanyakazi"), value: farm.employees.formatted())
                    LabeledContent(language.text("Manager", "Msimamizi"), value: farm.managerName ?? "Not recorded")
                    if let phone = farm.managerPhone { LabeledContent(language.text("Manager phone", "Simu ya msimamizi"), value: phone) }
                }
                Section(language.text("Farm rooms", "Vyumba vya shamba")) {
                    ForEach(farm.rooms) { room in
                        NavigationLink { FarmAnimalsView(farmID: farmID, roomID: room.id, title: room.name) } label: {
                            LabeledContent(room.name, value: store.herd.animals(in: farmID, roomID: room.id).count.formatted())
                        }
                    }
                    NavigationLink { FarmAnimalsView(farmID: farmID, roomID: nil, title: "Unassigned animals") } label: {
                        LabeledContent("Unassigned animals", value: store.herd.animals(in: farmID, roomID: nil).count.formatted())
                    }
                    Button { addRoom = true } label: { Label(language.text("Add room", "Ongeza chumba"), systemImage: "plus.circle") }
                }
                Section(language.text("Farm tasks", "Kazi za shamba")) {
                    NavigationLink { FarmRemindersView(farmID: farmID) } label: { Label(language.text("Farm reminders", "Vikumbusho vya shamba"), systemImage: "bell") }
                }
                Section(language.text("Finances", "Fedha")) {
                    NavigationLink { FarmCostsView(farmID: farmID) } label: { Label("Purchases and expenses", systemImage: "cart") }
                    NavigationLink { FarmFinanceView(farmID: farmID) } label: { Label(language.text("Financial summary", "Muhtasari wa fedha"), systemImage: "chart.bar.xaxis") }
                }
                Section(language.text("Reports", "Ripoti")) {
                    NavigationLink { FarmAnimalsView(farmID: farmID, roomID: nil, title: "All farm animals", allRooms: true) } label: {
                        LabeledContent("All animals", value: store.herd.animals(in: farmID).count.formatted())
                    }
                    NavigationLink { FarmReportView(farmID: farmID) } label: { Label(language.text("Farm statistics", "Takwimu za shamba"), systemImage: "chart.bar") }
                }
            }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(farm.name).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                .toolbar { ToolbarItem(placement: .primaryAction) { Button(language.text("Edit", "Hariri")) { edit = true } } }
                .sheet(isPresented: $edit) { NavigationStack { FarmForm(existing: farm) } }
                .sheet(isPresented: $addRoom) { NavigationStack { RoomForm(farmID: farmID) } }
        } else { ContentUnavailableView(language.text("Farm not found", "Shamba halijapatikana"), systemImage: "house") }
    }
}
struct RoomForm: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let farmID: UUID
    @State private var name = ""
    @State private var error: String?
    var body: some View {
        Form {
            TextField("Room name or number", text: $name)
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Add room", "Ongeza chumba")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save) }
            }
    }
    private func save() {
        do { try store.addRoom(farmID: farmID, name: name); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct FarmAnimalsView: View {
    @Environment(\.demoLanguage) private var language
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
            if animals.isEmpty { ContentUnavailableView(language.text("No animals", "Hakuna wanyama"), systemImage: "tag", description: Text("Register or move an animal to this location.")) }
            ForEach(animals) { pig in
                NavigationLink { PigDetail(id: pig.id) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pig.tag).font(.headline)
                        Text(pig.breed).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(title).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}
struct FarmReportView: View {
    @Environment(\.demoLanguage) private var language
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
                LabeledContent(language.text("Unassigned", "Haijapangiwa"), value: (stats.active - stats.assignedToRoom).formatted())
            }
            Section("Recorded activities") {
                LabeledContent("Vaccinations", value: stats.vaccinationRecords.formatted())
                LabeledContent("Medications", value: stats.medicationRecords.formatted())
                LabeledContent("Dewormings", value: stats.dewormingRecords.formatted())
                LabeledContent("Health checks", value: stats.healthChecks.formatted())
                LabeledContent(language.text("Reproduction records", "Rekodi za uzazi"), value: stats.reproductionRecords.formatted())
            }
            Section("Sales and mortality") {
                LabeledContent("Recorded sales (TZS)", value: stats.totalSalesTZS.formatted())
                NavigationLink { FarmDispositionHistory(farmID: farmID, status: .sold) } label: { Text("Sales records") }
                NavigationLink { FarmDispositionHistory(farmID: farmID, status: .deceased) } label: { Text("Death records") }
            }
            Section { Text("Counts are based on the current or last assigned farm. Sales are recorded gross receipts, not profit. Mortality rates are not calculated. Purchases and other expenses are available in the financial summary.").font(.caption).foregroundStyle(.secondary) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Farm statistics", "Takwimu za shamba")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}
struct AnimalMovementForm: View {
    @Environment(\.demoLanguage) private var language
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
            Section(language.text("Animal", "Mnyama")) {
                LabeledContent(language.text("Animal ID", "Kitambulisho cha mnyama"), value: pig.tag)
                LabeledContent("Current farm", value: store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown")
                DatePicker("Movement date", selection: $date, in: Calendar.current.startOfDay(for: pig.movements.last?.date ?? pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section(language.text("Destination", "Mahali panapoelekezwa")) { FarmDestinationPicker(farmID: $farmID, roomID: $roomID) }
            if let error { Text(error).foregroundStyle(.red) }
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Move animal", "Hamisha mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save) }
            }
    }
    private func save() {
        do { try store.moveAnimal(pig.id, farmID: farmID, roomID: roomID, date: date); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct AnimalMovementHistory: View {
    @Environment(\.demoLanguage) private var language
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
        }.scrollContentBackground(.hidden).background(Palette.background).navigationTitle(language.text("Movement history", "Historia ya uhamisho")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
    }
}


