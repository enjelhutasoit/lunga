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
                Picker(language.text("Farm", "Shamba"), selection: $farmID) {
                    Text(language.text("All farms", "Mashamba yote")).tag(nil as UUID?)
                    ForEach(store.herd.farms) { farm in Text(farm.name).tag(Optional(farm.id)) }
                }
                Picker("Animal status", selection: $status) {
                    Text(language.text("All statuses", "Hali zote")).tag(nil as AnimalStatus?)
                    ForEach(AnimalStatus.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                }
                Picker("Vaccination records", selection: $filter) {
                    ForEach(RecordFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
            }
            if filtered.isEmpty {
                ContentUnavailableView(language.text("No matching animals", "Hakuna wanyama wanaolingana"), systemImage: "magnifyingglass", description: Text("Try another search or filter."))
            }
            ForEach(filtered) { pig in
                NavigationLink { PigDetail(id: pig.id) } label: {
                    HStack(spacing: 12) {
                        ReferenceArtwork(name: "ReferencePigThumbnail", fallback: "tag.fill", fill: true).frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 9)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Pig ID · \(pig.tag)").font(.headline)
                            Text("\(pig.breed) · \(pig.sex.rawValue)").font(.subheadline).foregroundStyle(.secondary)
                            Text((store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown farm") + " · " + pig.status.rawValue).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8); Text("\(pig.weight.formatted()) kg").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }.padding(.vertical, 6)
                }
            }
        }.listStyle(.insetGrouped).scrollContentBackground(.hidden).background(Palette.background)
            .navigationTitle(language.text("Animal records", "Rekodi za wanyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar(.visible, for: .navigationBar).searchable(text: $query, prompt: "Search tag, breed or source")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { lookup = true } label: { Label("Scan or enter QR", systemImage: "qrcode.viewfinder") }
                    Button { add = true } label: { Label(language.text("Register animal", "Sajili mnyama"), systemImage: "plus") }
                }
            }
            .sheet(isPresented: $add) { NavigationStack { RegistrationView(initialFarmID: farmID ?? Farm.demo.id) } }
            .sheet(isPresented: $lookup) { NavigationStack { AnimalLookupView() } }
    }
}
struct PigDetail: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    let id: UUID
    private enum Entry: String, Identifiable {
        case vaccination, medication, deworming, check, movement, profile, weight, sale, death
        var id: String { rawValue }
    }
    private enum DetailSection: Hashable { case vaccination, health, farrowing, reproduction, manage }
    @State private var selectedSection: DetailSection = .vaccination
    @State private var entry: Entry?
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == id }) {
            List {
                Section {
                    VStack(spacing: 0) {
                        ReferenceArtwork(name: "ReferencePigHero", fallback: "tag.fill", fill: true)
                            .frame(height: 190).frame(maxWidth: .infinity).clipped()
                            .accessibilityHidden(true)
                        ReferenceCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .center, spacing: 16) {
                                    VStack(spacing: 5) {
                                        Image(systemName: "tag.fill").font(.title2)
                                        Text(pig.tag).font(.headline).multilineTextAlignment(.center)
                                    }.foregroundStyle(Palette.ink).padding(12)
                                        .background(Palette.yellow, in: RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(pig.breed).font(.headline)
                                        Text(pig.status.rawValue).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 0)
                                }
                                Divider()
                                LabeledContent(language.text("Room", "Chumba"), value: roomName(farmID: pig.assignedFarmID, roomID: pig.roomID))
                                LabeledContent(language.text("Gender", "Jinsia"), value: pig.sex.rawValue)
                                LabeledContent(language.text("Date of birth", "Tarehe ya kuzaliwa"), value: pig.birthDate.formatted(date: .abbreviated, time: .omitted))
                                LabeledContent(language.text("Age", "Umri"), value: ageLabel(for: pig))
                                LabeledContent(language.text("Weight (kg)", "Uzito (kg)"), value: pig.weight.formatted())
                                if pig.sex == .female {
                                    LabeledContent("Recorded farrowings", value: pig.reproduction.filter { $0.details.kind == .farrowing }.count.formatted())
                                }
                            }.font(.subheadline)
                        }.padding(.horizontal, 12).padding(.top, -32)
                    }.listRowInsets(EdgeInsets()).listRowSeparator(.hidden).listRowBackground(Color.clear)
                }
                Section {
                    ReferenceTabStrip(items: [
                        (.vaccination, language.text("Vaccination", "Chanjo")),
                        (.health, language.text("Health", "Afya")),
                        (.farrowing, language.text("Farrowing", "Kuzaa")),
                        (.reproduction, language.text("Reproduction", "Uzazi")),
                        (.manage, language.text("Manage", "Simamia"))
                    ], selection: $selectedSection)
                    .listRowInsets(EdgeInsets()).listRowSeparator(.hidden)
                }
                switch selectedSection {
                case .vaccination:
                Section(language.text("Vaccination history", "Historia ya chanjo")) {
                    if pig.vaccinations.isEmpty { Text("No vaccinations recorded").foregroundStyle(.secondary) }
                    ForEach(pig.vaccinations.sorted { $0.date > $1.date }) { VaccinationRow(record: $0) }

                }
                case .health:
                Section(language.text("Medication history", "Historia ya dawa")) {
                    if pig.medications.isEmpty { Text("No medications recorded").foregroundStyle(.secondary) }
                    ForEach(pig.medications.sorted { $0.date > $1.date }) { MedicationRow(record: $0) }
                }
                Section(language.text("Deworming history", "Historia ya dawa za minyoo")) {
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
                Section(language.text("Health check history", "Historia ya uchunguzi wa afya")) {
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

                case .farrowing:
                    Section("Farrowing records") {
                        let records = pig.reproduction.filter { $0.details.kind == .farrowing }.sorted { $0.date > $1.date }
                        if records.isEmpty { Text("No farrowing records").foregroundStyle(.secondary) }
                        ForEach(records) { ReproductionRow(record: $0) }
                        if pig.sex == .female {
                            NavigationLink { ReproductionHistory(pigID: pig.id) } label: { Text("Reproduction records") }
                        }
                    }
                case .reproduction:
                    Section("Reproduction history") {
                        if pig.reproduction.isEmpty { Text("No reproduction records").foregroundStyle(.secondary) }
                        ForEach(pig.reproduction.sorted { $0.date > $1.date }) { ReproductionRow(record: $0) }
                        if pig.sex == .female {
                            NavigationLink { ReproductionHistory(pigID: pig.id) } label: { Text("Manage reproduction") }
                        }
                    }
                case .manage:
                Section(language.text("Identification", "Utambulisho")) {
                    NavigationLink { AnimalQRView(pig: pig) } label: { Label(language.text("Animal QR code", "Msimbo wa QR wa mnyama"), systemImage: "qrcode") }
                }
                Section(language.text("Lifecycle", "Mzunguko wa maisha")) {
                    if let disposition = pig.disposition {
                        DispositionRow(record: disposition)
                        Text("This animal's history is read-only.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Button { entry = .sale } label: { Label(language.text("Record sale", "Rekodi mauzo"), systemImage: "banknote") }
                        Button { entry = .death } label: { Label(language.text("Record death", "Rekodi kifo"), systemImage: "archivebox") }
                    }
                }
                Section("Growth and profile") {
                    Button { entry = .profile } label: { Label("Edit animal profile", systemImage: "square.and.pencil") }.disabled(pig.status != .active)
                    Button { entry = .weight } label: { Label(language.text("Record weight", "Rekodi uzito"), systemImage: "scalemass") }.disabled(pig.status != .active)
                    NavigationLink { WeightHistoryView(pigID: pig.id) } label: {
                        LabeledContent(language.text("Weight history", "Historia ya uzito"), value: pig.weights.count.formatted())
                    }
                }
                Section(language.text("Health activities", "Shughuli za afya")) {
                    Button { entry = .vaccination } label: {
                        Label(language.text("Record vaccination", "Rekodi chanjo"), systemImage: "syringe").font(.headline)
                    }
                    Button { entry = .medication } label: {
                        Label(language.text("Record medication", "Rekodi dawa"), systemImage: "cross.case").font(.headline)
                    }
                    Button { entry = .deworming } label: {
                        Label(language.text("Record deworming", "Rekodi dawa ya minyoo"), systemImage: "calendar.badge.plus").font(.headline)
                    }
                    Button { entry = .check } label: {
                        Label(language.text("Record health check", "Rekodi uchunguzi wa afya"), systemImage: "stethoscope").font(.headline)
                    }
                }.disabled(pig.status != .active)
                if pig.sex == .female {
                    Section(language.text("Reproduction", "Uzazi")) {
                        NavigationLink { ReproductionHistory(pigID: pig.id) } label: {
                            LabeledContent(language.text("Reproduction records", "Rekodi za uzazi"), value: pig.reproduction.count.formatted())
                        }
                    }
                }
                Section(language.text("Livestock procedures", "Taratibu za mifugo")) {
                    NavigationLink { LivestockProceduresView(pigID: pig.id) } label: {
                        LabeledContent("Procedure and feeding records", value: pig.procedures.count.formatted())
                    }
                }
                Section(language.text("Farm and room", "Shamba na chumba")) {
                    LabeledContent(language.text("Farm", "Shamba"), value: store.herd.farm(id: pig.assignedFarmID)?.name ?? "Unknown farm")
                    LabeledContent(language.text("Room", "Chumba"), value: roomName(farmID: pig.assignedFarmID, roomID: pig.roomID))
                    Button { entry = .movement } label: { Label(language.text("Record movement", "Rekodi uhamisho"), systemImage: "arrow.left.arrow.right") }.disabled(pig.status != .active)
                    if !pig.movements.isEmpty {
                        NavigationLink { AnimalMovementHistory(pigID: pig.id) } label: { Text(language.text("Movement history", "Historia ya uhamisho")) }
                    }
                }
                Section(language.text("Origin and family", "Asili na ukoo")) {
                    LabeledContent(language.text("Source", "Chanzo"), value: pig.source ?? "Not recorded")
                    LabeledContent("Sire tag", value: pig.sireTag ?? "Not recorded")
                    LabeledContent("Dam tag", value: pig.damTag ?? "Not recorded")
                }
                Section(language.text("Health notes", "Maelezo ya afya")) {
                    Text(pig.healthNotes ?? "Not recorded").foregroundStyle(pig.healthNotes == nil ? Color.secondary : Color.primary)
                }
                }
            }.listStyle(.insetGrouped).scrollContentBackground(.hidden).background(Palette.background)
                .navigationTitle(pig.tag).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
                .toolbar(.visible, for: .navigationBar).toolbar(.hidden, for: .tabBar)
                .sheet(item: $entry) { item in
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
        } else { ContentUnavailableView(language.text("Animal not found", "Mnyama hajapatikana"), systemImage: "questionmark.folder") }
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
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var tag = ""
    @State private var breed = ""
    @State private var weight = ""
    @State private var source = ""
    @State private var sireTag = ""
    @State private var damTag = ""
    @State private var healthNotes = ""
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
            Section(language.text("Basic information", "Taarifa za msingi")) {
                TextField("Animal tag / ID", text: $tag).textInputAutocapitalization(.characters)
                TextField(language.text("Breed", "Aina ya nguruwe"), text: $breed)
                Picker(language.text("Sex", "Jinsia"), selection: $sex) { ForEach(Sex.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                DatePicker(language.text("Birth date", "Tarehe ya kuzaliwa"), selection: $birth, in: ...Date.now, displayedComponents: .date)
                TextField(language.text("Weight (kg)", "Uzito (kg)"), text: $weight).keyboardType(.decimalPad)
            }
            Section(language.text("Farm and room", "Shamba na chumba")) { FarmDestinationPicker(farmID: $farmID, roomID: $roomID) }
            Section("Source (optional)") { TextField("Farm of origin or supplier", text: $source) }
            Section("Family (optional)") {
                TextField("Sire tag", text: $sireTag).textInputAutocapitalization(.characters)
                TextField("Dam tag", text: $damTag).textInputAutocapitalization(.characters)
            }
            Section("Health (optional)") {
                TextField("Initial observations", text: $healthNotes, axis: .vertical).lineLimit(3...5)
            }
            if let error { Section { Text(error).foregroundStyle(.red) } }
        }.navigationTitle(language.text("Register animal", "Sajili mnyama")).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Hifadhi"), action: save).fontWeight(.semibold) } }
    }
    private func save() {
        do {
            let text = weight.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let kg = Double(text.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")) else { throw FarmError.invalidFields }
            try store.add(Pig(tag: tag, breed: breed, sex: sex, birthDate: birth, weight: kg, source: source, sireTag: sireTag, damTag: damTag, healthNotes: healthNotes, farmID: farmID, roomID: roomID)); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
