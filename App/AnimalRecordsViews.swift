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

struct RecordsView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var query = ""
    @State private var add = false
    @State private var filter: RecordFilter = .all
    @State private var farmID: UUID?
    @State private var status: AnimalStatus? = .active
    @State private var lookup = false
    var filtered: [Pig] { store.herd.records(matching: query, filter: filter, farmID: farmID, status: status) }
    var body: some View {
        List {
            Section {
                Picker("Farm", selection: $farmID) {
                    Text("All farms").tag(nil as UUID?)
                    ForEach(store.herd.farms) { farm in Text(farm.name).tag(Optional(farm.id)) }
                }
                Picker("Animal status", selection: $status) {
                    Text("All statuses").tag(nil as AnimalStatus?)
                    ForEach(AnimalStatus.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                }
                Picker("Vaccination records", selection: $filter) {
                    ForEach(RecordFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
            }
            if filtered.isEmpty {
                ContentUnavailableView("No matching animals", systemImage: "magnifyingglass", description: Text("Try another search or filter."))
            }
            ForEach(filtered) { pig in
                NavigationLink { PigDetail(id: pig.id) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "tag.fill").foregroundStyle(Palette.green).frame(width: 42, height: 42).background(Palette.lime.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Pig ID · \(pig.tag)").font(.headline)
                            Text("\(pig.breed) · \(pig.sex.rawValue)").font(.subheadline).foregroundStyle(.secondary)
                            Text((store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown farm") + " · " + pig.status.rawValue).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(); Text("\(pig.weight.formatted()) kg").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }.padding(.vertical, 6)
                }
            }
        }.navigationTitle(language.text("Animal records", "Rekodi za wanyama")).searchable(text: $query, prompt: "Search tag, breed or source")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { lookup = true } label: { Label("Scan or enter QR", systemImage: "qrcode.viewfinder") }
                    Button { add = true } label: { Label("Register animal", systemImage: "plus") }
                }
            }
            .sheet(isPresented: $add) { NavigationStack { RegistrationView(initialFarmID: farmID ?? Farm.demo.id) } }
            .sheet(isPresented: $lookup) { NavigationStack { AnimalLookupView() } }
    }
}
struct PigDetail: View {
    @Environment(FarmStore.self) private var store
    let id: UUID
    private enum Entry: String, Identifiable {
        case vaccination, medication, deworming, check, movement, profile, weight, sale, death
        var id: String { rawValue }
    }
    @State private var entry: Entry?
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == id }) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            Image(systemName: "tag.fill").font(.title).foregroundStyle(Palette.green)
                                .padding(14).background(Palette.lime, in: RoundedRectangle(cornerRadius: 16))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Pig ID").font(.caption).foregroundStyle(.secondary)
                                Text(pig.tag).font(.title.bold())
                                Text(pig.breed).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        Divider()
                        LabeledContent("Status", value: pig.status.rawValue)
                        LabeledContent("Gender", value: pig.sex.rawValue)
                        LabeledContent("Weight (kg)", value: pig.weight.formatted())
                        LabeledContent("Date of birth", value: pig.birthDate.formatted(date: .abbreviated, time: .omitted))
                        LabeledContent("Age", value: ageLabel(for: pig))
                    }.padding(.vertical, 8)
                }
                Section("Identification") {
                    NavigationLink { AnimalQRView(pig: pig) } label: { Label("Animal QR code", systemImage: "qrcode") }
                }
                Section("Lifecycle") {
                    if let disposition = pig.disposition {
                        DispositionRow(record: disposition)
                        Text("This animal's history is read-only.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Button { entry = .sale } label: { Label("Record sale", systemImage: "banknote") }
                        Button { entry = .death } label: { Label("Record death", systemImage: "archivebox") }
                    }
                }
                Section("Growth and profile") {
                    Button { entry = .profile } label: { Label("Edit animal profile", systemImage: "square.and.pencil") }.disabled(pig.status != .active)
                    Button { entry = .weight } label: { Label("Record weight", systemImage: "scalemass") }.disabled(pig.status != .active)
                    NavigationLink { WeightHistoryView(pigID: pig.id) } label: {
                        LabeledContent("Weight history", value: pig.weights.count.formatted())
                    }
                }
                Section("Health activities") {
                    Button { entry = .vaccination } label: {
                        Label("Record vaccination", systemImage: "syringe").font(.headline)
                    }
                    Button { entry = .medication } label: {
                        Label("Record medication", systemImage: "cross.case").font(.headline)
                    }
                    Button { entry = .deworming } label: {
                        Label("Record deworming", systemImage: "calendar.badge.plus").font(.headline)
                    }
                    Button { entry = .check } label: {
                        Label("Record health check", systemImage: "stethoscope").font(.headline)
                    }
                }.disabled(pig.status != .active)
                if pig.sex == .female {
                    Section("Reproduction") {
                        NavigationLink { ReproductionHistory(pigID: pig.id) } label: {
                            LabeledContent("Reproduction records", value: pig.reproduction.count.formatted())
                        }
                    }
                }
                Section("Livestock procedures") {
                    NavigationLink { LivestockProceduresView(pigID: pig.id) } label: {
                        LabeledContent("Procedure and feeding records", value: pig.procedures.count.formatted())
                    }
                }
                Section("Farm and room") {
                    LabeledContent("Farm", value: store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown farm")
                    LabeledContent("Room", value: roomName(farmID: pig.assignedFarmID, roomID: pig.roomID))
                    Button { entry = .movement } label: { Label("Record movement", systemImage: "arrow.left.arrow.right") }.disabled(pig.status != .active)
                    if !pig.movements.isEmpty {
                        NavigationLink { AnimalMovementHistory(pigID: pig.id) } label: { Text("Movement history") }
                    }
                }
                Section("Origin and family") {
                    LabeledContent("Source", value: pig.source ?? "Not recorded")
                    LabeledContent("Sire tag", value: pig.sireTag ?? "Not recorded")
                    LabeledContent("Dam tag", value: pig.damTag ?? "Not recorded")
                }
                Section("Health notes") {
                    Text(pig.healthNotes ?? "Not recorded").foregroundStyle(pig.healthNotes == nil ? Color.secondary : Color.primary)
                }
                Section("Vaccination history") {
                    if pig.vaccinations.isEmpty { Text("No vaccinations recorded").foregroundStyle(.secondary) }
                    ForEach(pig.vaccinations.sorted { $0.date > $1.date }) { VaccinationRow(record: $0) }

                }
                Section("Medication history") {
                    if pig.medications.isEmpty { Text("No medications recorded").foregroundStyle(.secondary) }
                    ForEach(pig.medications.sorted { $0.date > $1.date }) { MedicationRow(record: $0) }
                }
                Section("Deworming history") {
                    if pig.dewormings.isEmpty { Text("No deworming recorded").foregroundStyle(.secondary) }
                    ForEach(pig.dewormings.sorted { $0.date > $1.date }) { record in
                        LabeledContent {
                            VStack(alignment: .trailing) {
                                Text(record.drug)
                                Text(record.date, style: .date).font(.caption)
                            }
                        } label: { Text("Dewormed on") }
                    }
                }
                Section("Health check history") {
                    if pig.healthChecks.isEmpty { Text("No health checks recorded").foregroundStyle(.secondary) }
                    ForEach(pig.healthChecks.sorted { $0.date > $1.date }) { record in
                        VStack(alignment: .leading, spacing: 8) {
                            LabeledContent("Checked on", value: record.date.formatted(date: .abbreviated, time: .omitted))
                            LabeledContent("Symptoms", value: record.symptoms)
                            if let temp = record.temperatureC { LabeledContent("Temperature (°C)", value: temp.formatted()) }
                            if let comment = record.comment { LabeledContent("Comment", value: comment) }
                        }.font(.subheadline).padding(.vertical, 6)
                    }
                }
            }.navigationTitle(pig.tag).sheet(item: $entry) { item in
                NavigationStack {
                    switch item {
                    case .vaccination: VaccinationForm(pig: pig)
                    case .medication: MedicationForm(pig: pig)
                    case .deworming: DewormingForm(pig: pig)
                    case .check: HealthCheckForm(pig: pig)
                    case .movement: AnimalMovementForm(pig: pig)
                    case .profile: AnimalProfileForm(pig: pig)
                    case .weight: WeightEntryForm(pig: pig)
                    case .sale: DispositionForm(pig: pig, status: .sold)
                    case .death: DispositionForm(pig: pig, status: .deceased)
                    }
                }
            }
        } else { ContentUnavailableView("Animal not found", systemImage: "questionmark.folder") }
    }
    private func roomName(farmID: UUID, roomID: UUID?) -> String {
        guard let roomID else { return "Unassigned" }
        return store.herd.farm(id: farmID)?.rooms.first(where: { $0.id == roomID })?.name ?? "Unknown room"
    }
    private func ageLabel(for pig: Pig) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .day]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: pig.birthDate, to: max(pig.birthDate, Date.now)) ?? "—"
    }
}
struct RegistrationView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var tag = "", breed = "", weight = ""
    @State private var source = "", sireTag = "", damTag = "", healthNotes = ""
    @State private var farmID = Farm.demo.id
    @State private var roomID: UUID?
    @State private var sex: Sex = .female
    @State private var birth = Date.now
    @State private var error: String?
    init(initialFarmID: UUID = Farm.demo.id) {
        _farmID = State(initialValue: initialFarmID)
    }
    var body: some View {
        Form {
            Section("Basic information") {
                TextField("Animal tag / ID", text: $tag).textInputAutocapitalization(.characters)
                TextField("Breed", text: $breed)
                Picker("Sex", selection: $sex) { ForEach(Sex.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                DatePicker("Birth date", selection: $birth, in: ...Date.now, displayedComponents: .date)
                TextField("Weight (kg)", text: $weight).keyboardType(.decimalPad)
            }
            Section("Farm and room") { FarmDestinationPicker(farmID: $farmID, roomID: $roomID) }
            Section("Source (optional)") { TextField("Farm of origin or supplier", text: $source) }
            Section("Family (optional)") {
                TextField("Sire tag", text: $sireTag).textInputAutocapitalization(.characters)
                TextField("Dam tag", text: $damTag).textInputAutocapitalization(.characters)
            }
            Section("Health (optional)") {
                TextField("Initial observations", text: $healthNotes, axis: .vertical).lineLimit(3...5)
            }
            if let error { Section { Text(error).foregroundStyle(.red) } }
        }.navigationTitle("Register animal").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) } }
    }
    private func save() {
        do {
            let text = weight.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let kg = Double(text.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")) else { throw FarmError.invalidFields }
            try store.add(Pig(tag: tag, breed: breed, sex: sex, birthDate: birth, weight: kg, source: source, sireTag: sireTag, damTag: damTag, healthNotes: healthNotes, farmID: farmID, roomID: roomID)); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
