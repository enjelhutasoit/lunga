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

@main struct PigFarmApp: App {
    @State private var store = FarmStore()
    var body: some Scene {
        WindowGroup {
            DemoSessionRoot().environment(store).tint(Palette.green)
        }
    }
}
@MainActor @Observable final class FarmStore {
    private(set) var herd: Herd
    private let file: URL
    var loadWarning: String?
    init() {
        file = URL.applicationSupportDirectory.appending(path: "pig-farm-demo.json")
        if FileManager.default.fileExists(atPath: file.path) {
            do { herd = try JSONDecoder().decode(Herd.self, from: Data(contentsOf: file)) }
            catch { herd = .sample; loadWarning = "Saved records could not be read. Changes are disabled to protect the original file." }
        } else { herd = .sample }
    }
    func add(_ pig: Pig) throws { var next = herd; try next.add(pig); try save(next) }
    func vaccinate(_ id: UUID, _ record: Vaccination) throws { var next = herd; try next.vaccinate(pigID: id, record: record); try save(next) }
    func medicate(_ id: UUID, _ record: Medication) throws { var next = herd; try next.medicate(pigID: id, record: record); try save(next) }
    func deworm(_ id: UUID, _ record: Deworming) throws { var next = herd; try next.deworm(pigID: id, record: record); try save(next) }
    func recordHealthCheck(_ id: UUID, _ record: HealthCheck) throws { var next = herd; try next.recordHealthCheck(pigID: id, record: record); try save(next) }
    func recordReproduction(_ id: UUID, _ record: ReproductionRecord) throws {
        var next = herd
        try next.recordReproduction(pigID: id, record: record)
        try save(next)
    }
    func addFarm(_ farm: Farm) throws { var next = herd; try next.addFarm(farm); try save(next) }
    func updateFarm(_ farm: Farm) throws { var next = herd; try next.updateFarm(farm); try save(next) }
    func addRoom(farmID: UUID, name: String) throws { var next = herd; try next.addRoom(farmID: farmID, name: name); try save(next) }
    func moveAnimal(_ id: UUID, farmID: UUID, roomID: UUID?, date: Date) throws {
        var next = herd
        try next.moveAnimal(pigID: id, toFarmID: farmID, toRoomID: roomID, date: date)
        try save(next)
    }
    func updateAnimalProfile(_ id: UUID, update: AnimalProfileUpdate) throws {
        var next = herd
        try next.updateAnimalProfile(pigID: id, update: update)
        try save(next)
    }
    func recordWeight(_ id: UUID, record: WeightRecord) throws {
        var next = herd
        try next.recordWeight(pigID: id, record: record)
        try save(next)
    }
    func recordDisposition(_ id: UUID, disposition: AnimalDisposition) throws {
        var next = herd
        try next.recordDisposition(pigID: id, disposition: disposition)
        try save(next)
    }
    func recordCost(_ cost: FarmCost) throws {
        var next = herd
        try next.recordCost(cost)
        try save(next)
    }
    func addListing(_ listing: AnimalListing) throws {
        var next = herd
        try next.addListing(listing)
        try save(next)
    }
    func removeListing(id: UUID) throws {
        var next = herd
        try next.removeListing(id: id)
        try save(next)
    }
    func placeDemoOrder(quantities: [String: Int]) throws {
        var next = herd
        try next.placeDemoOrder(quantities: quantities)
        try save(next)
    }
    func enterDemo(profile: DemoProfile, language: DemoLanguage) throws {
        var next = herd
        try next.enterDemo(profile: profile, language: language)
        try save(next)
    }
    func updateDemoProfile(_ profile: DemoProfile) throws {
        var next = herd
        try next.updateDemoProfile(profile)
        try save(next)
    }
    func setDemoLanguage(_ language: DemoLanguage) throws {
        var next = herd
        next.setDemoLanguage(language)
        try save(next)
    }
    func leaveDemo() throws {
        var next = herd
        next.leaveDemo()
        try save(next)
    }
    func recordProcedure(_ id: UUID, procedure: LivestockProcedure) throws {
        var next = herd
        try next.recordProcedure(pigID: id, procedure: procedure)
        try save(next)
    }
    func addReminder(_ reminder: FarmReminder) throws {
        var next = herd
        try next.addReminder(reminder)
        try save(next)
    }
    func completeReminder(id: UUID) throws {
        var next = herd
        try next.completeReminder(id: id)
        try save(next)
        FarmReminderNotifications.cancel(id: id)
    }
    func removeReminder(id: UUID) throws {
        var next = herd
        try next.removeReminder(id: id)
        try save(next)
        FarmReminderNotifications.cancel(id: id)
    }
    private func save(_ next: Herd) throws {
        if let loadWarning { throw NSError(domain: "FarmStore", code: 1, userInfo: [NSLocalizedDescriptionKey: loadWarning]) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: file, options: .atomic)
        herd = next
    }
}
enum Palette {
    static let green = Color(red: 0.12, green: 0.42, blue: 0.24)
    static let lime = Color(red: 0.82, green: 0.91, blue: 0.59)
    // Accent inspired by the Android dashboard. Darker green remains the accessible text color.
    static let farmAccent = Color(red: 122.0 / 255, green: 185.0 / 255, blue: 37.0 / 255)
}
enum FarmTab: Hashable { case home, records, health, farms, market }
struct RootView: View {
    @Environment(\.demoLanguage) private var language
    @State private var tab: FarmTab = .home
    @State private var showWarning = false
    @Environment(FarmStore.self) private var store
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { Dashboard(tab: $tab) }.tabItem { Label(language.text("Home", "Mwanzo"), systemImage: "house") }.tag(FarmTab.home)
            NavigationStack { RecordsView() }.tabItem { Label(language.text("Records", "Rekodi"), systemImage: "list.bullet.rectangle") }.tag(FarmTab.records)
            NavigationStack { HealthView() }.tabItem { Label(language.text("Health", "Afya"), systemImage: "cross.case") }.tag(FarmTab.health)
            NavigationStack { FarmListView() }.tabItem { Label(language.text("Farms", "Mashamba"), systemImage: "house.and.flag") }.tag(FarmTab.farms)
            NavigationStack { MarketplaceView() }.tabItem { Label(language.text("Market", "Soko"), systemImage: "cart") }.tag(FarmTab.market)
        }
        .onAppear { showWarning = store.loadWarning != nil }
        .alert("Local storage", isPresented: $showWarning) {
            Button("OK") { }
        } message: { Text(store.loadWarning ?? "") }
    }
}
struct Dashboard: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @Binding var tab: FarmTab
    @State private var add = false
    private var recentActivity: [HealthActivity] { Array(store.herd.healthActivity.prefix(3)) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(language.text("DEMO FARM", "SHAMBA LA MFANO"), systemImage: "leaf.fill")
                        .font(.caption.weight(.semibold)).tracking(2).foregroundStyle(Palette.lime)
                    Text(store.herd.farms.count == 1 ? (store.herd.farms.first?.name ?? language.text("Your farms", "Mashamba yako")) : language.text("Your farms", "Mashamba yako")).font(.title.bold()).foregroundStyle(.white)
                    Text("\(store.herd.farms.count) " + language.text("farm(s) · Current inventory", "shamba/mashamba · Orodha ya sasa")).font(.subheadline).foregroundStyle(.white)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(store.herd.pigs.filter { $0.status == .active }.count)").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text(language.text("active pigs", "nguruwe hai shambani")).font(.subheadline)
                    }.foregroundStyle(.white)
                    Capsule().fill(Palette.farmAccent).frame(height: 5).accessibilityHidden(true)
                }.frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20).background(Palette.green, in: RoundedRectangle(cornerRadius: 22))
                Text(language.text("Herd overview", "Muhtasari wa kundi")).font(.title2.bold())
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { metrics }
                    VStack(spacing: 12) { metrics }
                }
                Text(language.text("Farm activities", "Shughuli za shamba")).font(.title2.bold())
                NavigationLink { FarmRemindersView(farmID: nil) } label: {
                    ActionRow(title: language.text("Farm reminders", "Vikumbusho vya shamba"), subtitle: language.text("Plan and complete farm tasks", "Panga na kamilisha kazi za shamba"), icon: "bell")
                }.buttonStyle(.plain)
                Button { tab = .market } label: {
                    ActionRow(title: language.text("Marketplace", "Soko"), subtitle: language.text("Local listings and simulated product orders", "Matangazo ya ndani na oda za majaribio"), icon: "cart")
                }.buttonStyle(.plain)
                Button { tab = .farms } label: {
                    ActionRow(title: language.text("Farm management", "Usimamizi wa mashamba"), subtitle: language.text("Farms, rooms and reports", "Mashamba, vyumba na ripoti"), icon: "house.and.flag")
                }.buttonStyle(.plain)
                Button { add = true } label: { ActionRow(title: language.text("Register an animal", "Sajili mnyama"), subtitle: language.text("Add a pig to your herd", "Ongeza nguruwe kwenye kundi"), icon: "plus.circle.fill") }.buttonStyle(.plain)
                Button { tab = .records } label: { ActionRow(title: language.text("Animal records", "Rekodi za wanyama"), subtitle: language.text("Browse and manage your herd", "Vinjari na simamia kundi"), icon: "list.bullet.rectangle") }.buttonStyle(.plain)
                Button { tab = .health } label: { ActionRow(title: language.text("Animal health records", "Rekodi za afya ya wanyama"), subtitle: language.text("Vaccinations, medications and health checks", "Chanjo, dawa na uchunguzi wa afya"), icon: "cross.case") }.buttonStyle(.plain)
                NavigationLink { ReproductionOverview() } label: {
                    ActionRow(title: language.text("Reproduction", "Uzazi"), subtitle: language.text("Heat, pregnancy, insemination and litter records", "Rekodi za joto, mimba, upandishaji na watoto"), icon: "heart.text.square")
                }.buttonStyle(.plain)
                HStack {
                    Text(language.text("Recent activity", "Shughuli za hivi karibuni")).font(.title2.bold())
                    Spacer()
                    Button(language.text("View all", "Tazama zote")) { tab = .health }.font(.subheadline.weight(.semibold))
                }
                if recentActivity.isEmpty {
                    Text(language.text("No health activity recorded yet.", "Hakuna shughuli za afya zilizorekodiwa bado.")).font(.subheadline).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                } else {
                    VStack(spacing: 0) {
                        ForEach(recentActivity.indices, id: \.self) { index in
                            let item = recentActivity[index]
                            NavigationLink { PigDetail(id: item.pigID) } label: {
                                HStack {
                                    HealthActivityRow(item: item)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                                }.padding(14).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            if index < recentActivity.count - 1 { Divider().padding(.horizontal, 14) }
                        }
                    }.background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                }
                Text(language.text("Independent iOS prototype · Fictional data", "Mfano huru wa iOS · Data za mfano")).font(.caption).foregroundStyle(.secondary)
            }.padding(20)
        }.background(Color(uiColor: .systemGroupedBackground)).navigationTitle(language.text("Farm overview", "Muhtasari wa shamba"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { DemoSettingsView() } label: {
                        Label(language.text("Profile and settings", "Wasifu na mipangilio"), systemImage: "person.crop.circle")
                    }
                }
            }
            .sheet(isPresented: $add) { NavigationStack { RegistrationView() } }
    }
    @ViewBuilder private var metrics: some View {
        Metric(title: language.text("Active with vaccine record", "Hai wenye rekodi ya chanjo"), value: store.herd.pigs.filter { $0.status == .active && !$0.vaccinations.isEmpty }.count, icon: "checkmark.shield")
        Metric(title: language.text("Active without record", "Hai bila rekodi"), value: store.herd.pigs.filter { $0.status == .active && $0.vaccinations.isEmpty }.count, icon: "clock")
    }
}
struct Metric: View {
    let title: String; let value: Int; let icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon).foregroundStyle(Palette.green).font(.title2)
            Text("\(value)").font(.title.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }.fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}
struct ActionRow: View {
    let title: String; let subtitle: String; let icon: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(Palette.green).frame(width: 42, height: 42).background(Palette.lime.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(subtitle).font(.caption).foregroundStyle(.secondary) }
            Spacer(); Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }.padding(14).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}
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
struct VaccinationForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var name = "", notes = "", quantity = "", withdrawal = ""
    @State private var reason = "", vetName = "", vetPhone = "", cost = ""
    @State private var date = Date.now
    @State private var hasExpiry = false
    @State private var expiry = Date.now
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") { LabeledContent("Animal ID", value: pig.tag) }
            Section("Vaccination details") {
                TextField("Vaccine type", text: $name)
                DatePicker("Date administered", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                Toggle("Record drug expiry date", isOn: $hasExpiry)
                if hasExpiry { DatePicker("Drug expiry date", selection: $expiry, displayedComponents: .date) }
                TextField("Drug quantity (ml)", text: $quantity).keyboardType(.decimalPad)
                TextField("Withdrawal time (days)", text: $withdrawal).keyboardType(.numberPad)
                TextField("Reason", text: $reason, axis: .vertical).lineLimit(2...4)
            }
            Section("Veterinarian (optional)") {
                TextField("Vet name", text: $vetName)
                TextField("Vet phone number", text: $vetPhone).keyboardType(.phonePad)
                TextField("Vet cost (TZS)", text: $cost).keyboardType(.decimalPad)
            }
            Section("Notes") { TextField("Notes (optional)", text: $notes, axis: .vertical).lineLimit(3...5) }
            if let error { Section { Text(error).foregroundStyle(.red) } }
            Section { Text("Record supplied values only. This demo does not recommend doses or calculate safe withdrawal periods.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Record vaccination").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func decimal(_ text: String, error: FarmError) throws -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let separator = Locale.current.decimalSeparator ?? "."
        guard let value = Double(trimmed.replacingOccurrences(of: separator, with: ".")), value.isFinite else { throw error }
        return value
    }
    private func save() {
        do {
            let daysText = withdrawal.trimmingCharacters(in: .whitespacesAndNewlines)
            let days = Int(daysText)
            if !daysText.isEmpty && days == nil { throw FarmError.invalidWithdrawal }
            let record = Vaccination(name: name, date: date, notes: notes,
                expiryDate: hasExpiry ? expiry : nil,
                quantityML: try decimal(quantity, error: .invalidQuantity),
                withdrawalDays: days, reason: reason, vetName: vetName, vetPhone: vetPhone,
                costTZS: try decimal(cost, error: .invalidCost))
            try store.vaccinate(pig.id, record)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct VaccinationRow: View {
    let record: Vaccination
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.name).font(.headline)
            LabeledContent("Administered on", value: record.date.formatted(date: .abbreviated, time: .omitted))
            if let expiry = record.expiryDate { LabeledContent("Drug expiry date", value: expiry.formatted(date: .abbreviated, time: .omitted)) }
            if let quantity = record.quantityML { LabeledContent("Drug quantity (ml)", value: quantity.formatted()) }
            if let days = record.withdrawalDays { LabeledContent("Withdrawal time (days)", value: days.formatted()) }
            if let reason = record.reason { LabeledContent("Reason", value: reason) }
            if let vet = record.vetName { LabeledContent("Vet name", value: vet) }
            if let phone = record.vetPhone { LabeledContent("Vet phone number", value: phone) }
            if let cost = record.costTZS { LabeledContent("Vet cost (TZS)", value: cost.formatted()) }
            if !record.notes.isEmpty { Text(record.notes).font(.caption).foregroundStyle(.secondary) }
        }.font(.subheadline).padding(.vertical, 6)
    }
}
struct MedicationForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var drug = "", disease = "", duration = "", quantity = "", withdrawal = ""
    @State private var vetName = "", vetPhone = ""
    @State private var date = Date.now
    @State private var hasExpiry = false
    @State private var expiry = Date.now
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") { LabeledContent("Animal ID", value: pig.tag) }
            Section("Medication details") {
                TextField("Drug used", text: $drug)
                TextField("Disease type", text: $disease)
                DatePicker("Date of diagnosis", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Drug duration (days)", text: $duration).keyboardType(.numberPad)
                Toggle("Record drug expiry date", isOn: $hasExpiry)
                if hasExpiry { DatePicker("Drug expiry date", selection: $expiry, displayedComponents: .date) }
                TextField("Drug quantity (ml)", text: $quantity).keyboardType(.decimalPad)
                TextField("Withdrawal time (days)", text: $withdrawal).keyboardType(.numberPad)
            }
            Section("Veterinarian (optional)") {
                TextField("Vet name", text: $vetName)
                TextField("Vet phone number", text: $vetPhone).keyboardType(.phonePad)
            }
            if let error { Section { Text(error).foregroundStyle(.red) } }
            Section { Text("Record supplied values only. This demo does not recommend treatment or determine safe withdrawal periods.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Record medication").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func wholeNumber(_ text: String, error: FarmError) throws -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let number = Int(trimmed) else { throw error }
        return number
    }
    private func volume() throws -> Double? {
        let trimmed = quantity.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let separator = Locale.current.decimalSeparator ?? "."
        guard let number = Double(trimmed.replacingOccurrences(of: separator, with: ".")), number.isFinite else { throw FarmError.invalidQuantity }
        return number
    }
    private func save() {
        do {
            let record = Medication(drug: drug, disease: disease, date: date,
                durationDays: try wholeNumber(duration, error: .invalidDuration),
                expiryDate: hasExpiry ? expiry : nil, quantityML: try volume(),
                withdrawalDays: try wholeNumber(withdrawal, error: .invalidWithdrawal),
                vetName: vetName, vetPhone: vetPhone)
            try store.medicate(pig.id, record)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct MedicationRow: View {
    let record: Medication
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.drug).font(.headline)
            LabeledContent("Disease type", value: record.disease)
            LabeledContent("Date of diagnosis", value: record.date.formatted(date: .abbreviated, time: .omitted))
            if let duration = record.durationDays { LabeledContent("Drug duration (days)", value: duration.formatted()) }
            if let expiry = record.expiryDate { LabeledContent("Drug expiry date", value: expiry.formatted(date: .abbreviated, time: .omitted)) }
            if let quantity = record.quantityML { LabeledContent("Drug quantity (ml)", value: quantity.formatted()) }
            if let days = record.withdrawalDays { LabeledContent("Withdrawal time (days)", value: days.formatted()) }
            if let vet = record.vetName { LabeledContent("Vet name", value: vet) }
            if let phone = record.vetPhone { LabeledContent("Vet phone number", value: phone) }
        }.font(.subheadline).padding(.vertical, 6)
    }
}
struct DewormingForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var drug = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                if let last = pig.dewormings.map(\.date).max() {
                    LabeledContent("Last deworming", value: last.formatted(date: .abbreviated, time: .omitted))
                } else { LabeledContent("Last deworming", value: "Not recorded") }
            }
            Section("Deworming details") {
                DatePicker("Date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Drug used", text: $drug)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Record supplied values only. Next deworming dates are not calculated by this demo.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Record deworming").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do { try store.deworm(pig.id, Deworming(date: date, drug: drug)); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}
struct HealthCheckForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var symptoms = "", temperature = "", comment = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") { LabeledContent("Animal ID", value: pig.tag) }
            Section("Health observations") {
                DatePicker("Date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Symptoms", text: $symptoms, axis: .vertical).lineLimit(2...5)
                TextField("Animal temperature (°C)", text: $temperature).keyboardType(.decimalPad)
                TextField("Comment (optional)", text: $comment, axis: .vertical).lineLimit(2...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Observations are not a diagnosis. Consult a qualified veterinarian for assessment.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Record health check").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            let text = temperature.trimmingCharacters(in: .whitespacesAndNewlines)
            let separator = Locale.current.decimalSeparator ?? "."
            let value = Double(text.replacingOccurrences(of: separator, with: "."))
            if !text.isEmpty && value == nil { throw FarmError.invalidTemperature }
            try store.recordHealthCheck(pig.id, HealthCheck(date: date, symptoms: symptoms, temperatureC: value, comment: comment))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
struct HealthActivityRow: View {
    let item: HealthActivity
    private var icon: String {
        switch item.kind {
        case .vaccination: "syringe"
        case .medication: "cross.case"
        case .deworming: "calendar.badge.plus"
        case .check: "stethoscope"
        }
    }
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(Palette.green).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(item.tag).font(.headline)
                Text(item.kind.rawValue + " · " + item.summary).font(.subheadline).foregroundStyle(.secondary)
                Text(item.date, style: .date).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
struct HealthView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    var body: some View {
        List {
            Section("Recent health activity") {
                if store.herd.healthActivity.isEmpty { Text("No health activity recorded").foregroundStyle(.secondary) }
                ForEach(store.herd.healthActivity) { item in
                    NavigationLink { PigDetail(id: item.pigID) } label: { HealthActivityRow(item: item) }
                }
            }
            Section("Animal health records") {
                ForEach(store.herd.pigs) { pig in
                    NavigationLink { PigDetail(id: pig.id) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(pig.tag).font(.headline)
                            Text(pig.breed).font(.caption).foregroundStyle(.secondary)
                            Text("\(pig.vaccinations.count) vaccinations · \(pig.medications.count) medications")
                            Text("\(pig.dewormings.count) dewormings · \(pig.healthChecks.count) checks")
                        }.font(.subheadline)
                    }
                }
            }
            Section { Text("Recorded observations do not establish an animal's health or treatment status.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Animal health", "Afya ya wanyama"))
    }
}

struct ReproductionOverview: View {
    @Environment(FarmStore.self) private var store
    private var females: [Pig] { store.herd.records().filter { $0.sex == .female } }
    var body: some View {
        List {
            if females.isEmpty {
                ContentUnavailableView("No female animals", systemImage: "tag", description: Text("Register a female animal to record reproduction."))
            }
            ForEach(females) { pig in
                NavigationLink { ReproductionHistory(pigID: pig.id) } label: {
                    LabeledContent {
                        Text(pig.reproduction.count.formatted() + " records").foregroundStyle(.secondary)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pig.tag).font(.headline)
                            Text(pig.breed).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }.navigationTitle("Reproduction")
    }
}

struct ReproductionHistory: View {
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var entry: ReproductionKind?
    @State private var filter: ReproductionKind?
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID && $0.sex == .female }) {
            List {
                Section("Record activity") {
                    ForEach(ReproductionKind.allCases) { kind in
                        Button { entry = kind } label: { Label(kind.rawValue, systemImage: "plus.circle") }.disabled(pig.status != .active)
                    }
                }
                Section("History") {
                    Picker("Type", selection: $filter) {
                        Text("All").tag(nil as ReproductionKind?)
                        ForEach(ReproductionKind.allCases) { kind in Text(kind.rawValue).tag(Optional(kind)) }
                    }
                    let records = pig.reproduction.filter { filter == nil || $0.details.kind == filter }.sorted {
                        if $0.date != $1.date { return $0.date > $1.date }
                        return $0.id.uuidString < $1.id.uuidString
                    }
                    if records.isEmpty { Text("No matching records").foregroundStyle(.secondary) }
                    ForEach(records) { record in ReproductionRow(record: record) }
                }
                Section { Text("Records are observations and historical entries, not reproductive predictions or treatment recommendations.").font(.caption).foregroundStyle(.secondary) }
            }.navigationTitle(pig.tag + " · Reproduction")
                .sheet(item: $entry) { kind in NavigationStack { ReproductionForm(pig: pig, kind: kind) } }
        } else {
            ContentUnavailableView("Animal unavailable", systemImage: "questionmark.folder")
        }
    }
}

struct ReproductionRow: View {
    let record: ReproductionRecord
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(record.details.kind.rawValue).font(.headline)
            Text(record.date, style: .date).font(.caption).foregroundStyle(.secondary)
            switch record.details {
            case let .heatDetection(onHeat):
                LabeledContent("On heat", value: onHeat ? "Yes" : "No")
            case let .pregnancyCheck(pregnant):
                LabeledContent("Pregnant (reported)", value: pregnant ? "Yes" : "No")
            case let .insemination(type, boarID, source, phone):
                LabeledContent("Insemination type", value: type)
                if let boarID { LabeledContent("Boar ID", value: boarID) }
                if let source { LabeledContent("Source", value: source) }
                if let phone { LabeledContent("Source phone", value: phone) }
            case let .farrowing(alive, dead, mummified, weight):
                LabeledContent("Alive", value: alive.formatted())
                LabeledContent("Dead", value: dead.formatted())
                LabeledContent("Mummified", value: mummified.formatted())
                if let weight { LabeledContent("Average weight (kg)", value: weight.formatted()) }
            case let .weaning(piglets, breed, crossBreed):
                LabeledContent("Piglets", value: piglets.formatted())
                LabeledContent("Breed type", value: breed)
                if let crossBreed { LabeledContent("Cross breed", value: crossBreed) }
            }
        }.font(.subheadline).padding(.vertical, 6)
    }
}

struct ReproductionForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let kind: ReproductionKind
    @State private var date = Date.now
    @State private var observation: Bool?
    @State private var type = "", boarID = "", source = "", sourcePhone = ""
    @State private var alive = "", dead = "0", mummified = "0", weight = ""
    @State private var piglets = "", breed = "", crossBreed = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                if kind == .heatDetection || kind == .insemination {
                    LabeledContent("Animal age", value: age)
                }
                DatePicker(kind == .weaning ? "Start date" : "Date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section(kind.rawValue) {
                switch kind {
                case .heatDetection, .pregnancyCheck:
                    Picker(kind == .heatDetection ? "On heat" : "Pregnant", selection: $observation) {
                        Text("Select").tag(nil as Bool?)
                        Text("Yes").tag(Optional(true))
                        Text("No").tag(Optional(false))
                    }
                case .insemination:
                    TextField("Insemination type", text: $type)
                    TextField("Boar ID (optional)", text: $boarID).textInputAutocapitalization(.characters)
                    TextField("Source (optional)", text: $source)
                    TextField("Source phone (optional)", text: $sourcePhone).keyboardType(.phonePad)
                case .farrowing:
                    TextField("Alive piglets", text: $alive).keyboardType(.numberPad)
                    TextField("Dead piglets", text: $dead).keyboardType(.numberPad)
                    TextField("Mummified piglets", text: $mummified).keyboardType(.numberPad)
                    TextField("Average piglet weight (kg, optional)", text: $weight).keyboardType(.decimalPad)
                case .weaning:
                    TextField("Number of piglets", text: $piglets).keyboardType(.numberPad)
                    TextField("Breed type", text: $breed)
                    TextField("Cross breed (optional)", text: $crossBreed)
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(kind.rawValue).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private var age: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .day]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: pig.birthDate, to: max(pig.birthDate, date)) ?? "—"
    }
    private func count(_ value: String) throws -> Int {
        guard let number = Int(value.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidLitter }
        return number
    }
    private func details() throws -> ReproductionDetails {
        switch kind {
        case .heatDetection:
            guard let observation else { throw FarmError.invalidReproduction }
            return .heatDetection(onHeat: observation)
        case .pregnancyCheck:
            guard let observation else { throw FarmError.invalidReproduction }
            return .pregnancyCheck(pregnant: observation)
        case .insemination:
            return .insemination(type: type, boarID: boarID, source: source, sourcePhone: sourcePhone)
        case .farrowing:
            let text = weight.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = Double(text.replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: "."))
            if !text.isEmpty && value == nil { throw FarmError.invalidLitter }
            return .farrowing(alive: try count(alive), dead: try count(dead), mummified: try count(mummified), averageWeightKg: value)
        case .weaning:
            return .weaning(piglets: try count(piglets), breed: breed, crossBreed: crossBreed)
        }
    }
    private func save() {
        do {
            try store.recordReproduction(pig.id, ReproductionRecord(date: date, details: try details()))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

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


struct AnimalProfileForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var breed: String
    @State private var source: String
    @State private var sireTag: String
    @State private var damTag: String
    @State private var healthNotes: String
    @State private var error: String?

    init(pig: Pig) {
        self.pig = pig
        _breed = State(initialValue: pig.breed)
        _source = State(initialValue: pig.source ?? "")
        _sireTag = State(initialValue: pig.sireTag ?? "")
        _damTag = State(initialValue: pig.damTag ?? "")
        _healthNotes = State(initialValue: pig.healthNotes ?? "")
    }

    var body: some View {
        Form {
            Section("Animal identification") {
                LabeledContent("Animal ID", value: pig.tag)
                LabeledContent("Sex", value: pig.sex.rawValue)
                LabeledContent("Birth date", value: pig.birthDate.formatted(date: .abbreviated, time: .omitted))
                TextField("Breed", text: $breed)
            }
            Section("Origin and family") {
                TextField("Source", text: $source)
                TextField("Sire tag", text: $sireTag).textInputAutocapitalization(.characters)
                TextField("Dam tag", text: $damTag).textInputAutocapitalization(.characters)
            }
            Section("Health notes") {
                TextField("Observations", text: $healthNotes, axis: .vertical).lineLimit(3...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section {
                Text("Identity, birth date and sex are preserved. Use weight records or animal movement to change weight and location.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("Edit animal").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }

    private func save() {
        do {
            try store.updateAnimalProfile(pig.id, update: AnimalProfileUpdate(breed: breed, source: source, sireTag: sireTag, damTag: damTag, healthNotes: healthNotes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct WeightEntryForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    @State private var date = Date.now
    @State private var weight = ""
    @State private var notes = ""
    @State private var error: String?

    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                LabeledContent("Current weight", value: pig.weight.formatted() + " kg")
            }
            Section("Measurement") {
                DatePicker("Date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
                TextField("Weight (kg)", text: $weight).keyboardType(.decimalPad)
                TextField("Notes (optional)", text: $notes, axis: .vertical).lineLimit(2...5)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section {
                Text("One measurement per day. The latest dated measurement determines the displayed weight.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("Record weight").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }

    private func save() {
        do {
            let value = weight.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
            guard let kilograms = Double(value) else { throw FarmError.invalidWeight }
            try store.recordWeight(pig.id, record: WeightRecord(date: date, kilograms: kilograms, notes: notes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct WeightHistoryView: View {
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var add = false

    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID }) {
            let records = pig.weights.sorted { $0.date < $1.date }
            List {
                Section("Current weight") {
                    Text(pig.weight.formatted() + " kg").font(.largeTitle.bold())
                        .accessibilityLabel("Current weight")
                        .accessibilityValue(pig.weight.formatted() + " kilograms")
                    if let latest = records.last {
                        Text(latest.date, style: .date).font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        Text("Registration weight; measurement date not recorded.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if records.count >= 2 {
                    Section("Weight trend") {
                        Chart(records) { record in
                            LineMark(x: .value("Date", record.date), y: .value("Weight (kg)", record.kilograms))
                                .foregroundStyle(Palette.green)
                            PointMark(x: .value("Date", record.date), y: .value("Weight (kg)", record.kilograms))
                                .foregroundStyle(Palette.green)
                        }
                        .chartYAxisLabel("kg")
                        .frame(height: 200)
                        .accessibilityLabel("Weight trend. Individual values are listed below.")
                        if let first = records.first, let last = records.last {
                            LabeledContent("Recorded change (kg)", value: (last.kilograms - first.kilograms).formatted())
                        }
                    }
                }
                Section("Measurements") {
                    if records.isEmpty {
                        Text("No dated measurements yet.").foregroundStyle(.secondary)
                    }
                    ForEach(Array(records.reversed())) { record in
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledContent(record.date.formatted(date: .abbreviated, time: .omitted), value: record.kilograms.formatted() + " kg")
                            if let notes = record.notes { Text(notes).font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                }
            }.navigationTitle("Weight history")
                .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Record weight", systemImage: "plus") }.disabled(pig.status != .active) } }
                .sheet(isPresented: $add) { NavigationStack { WeightEntryForm(pig: pig) } }
        } else {
            ContentUnavailableView("Animal not found", systemImage: "questionmark.folder")
        }
    }
}


struct DispositionRow: View {
    let record: AnimalDisposition
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent("Status", value: record.details.status.rawValue)
            LabeledContent("Date", value: record.date.formatted(date: .abbreviated, time: .omitted))
            switch record.details {
            case let .sale(amount, reason, details, name, phone):
                LabeledContent("Amount (TZS)", value: amount.formatted())
                LabeledContent("Reason", value: reason)
                if let details { LabeledContent("Sale details", value: details) }
                if let name { LabeledContent("Buyer name", value: name) }
                if let phone { LabeledContent("Buyer phone", value: phone) }
            case let .death(type, disease, reason):
                LabeledContent("Death type", value: type)
                if let disease { LabeledContent("Disease type", value: disease) }
                LabeledContent("Reason", value: reason)
            }
        }.font(.subheadline)
    }
}

struct DispositionForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let status: AnimalStatus
    @State private var date = Date.now
    @State private var amount = "", reason = "", details = "", buyerName = "", buyerPhone = ""
    @State private var deathType = "", disease = ""
    @State private var error: String?
    @State private var confirm = false
    private var isSale: Bool { status == .sold }
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                DatePicker("Date", selection: $date, in: min(Calendar.current.startOfDay(for: pig.latestRecordDate), Date.now)...Date.now, displayedComponents: .date)
            }
            Section(isSale ? "Sale details" : "Death details") {
                if isSale {
                    TextField("Amount (whole TZS)", text: $amount).keyboardType(.numberPad)
                    TextField("Sale details (optional)", text: $details, axis: .vertical).lineLimit(2...4)
                } else {
                    TextField("Death type", text: $deathType)
                    TextField("Disease type (optional)", text: $disease)
                }
                TextField("Reason", text: $reason, axis: .vertical).lineLimit(2...4)
            }
            if isSale {
                Section("Buyer (optional)") {
                    TextField("Buyer name", text: $buyerName)
                    TextField("Buyer phone", text: $buyerPhone).keyboardType(.phonePad)
                }
            }
            Section { Text("This removes the animal from active inventory and preserves its history. This demo does not support reversing the record.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(isSale ? "Record sale" : "Record death").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { confirm = true } }
            }
            .confirmationDialog("Finalize animal record?", isPresented: $confirm, titleVisibility: .visible) {
                Button(isSale ? "Confirm sale" : "Confirm death", role: .destructive, action: save)
                Button("Cancel", role: .cancel) { }
            }
    }
    private func save() {
        do {
            let value: DispositionDetails
            if isSale {
                guard let amount = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidDisposition }
                value = .sale(amountTZS: amount, reason: reason, details: details, buyerName: buyerName, buyerPhone: buyerPhone)
            } else {
                value = .death(type: deathType, disease: disease, reason: reason)
            }
            try store.recordDisposition(pig.id, disposition: AnimalDisposition(date: date, details: value))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct FarmDispositionHistory: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    let status: AnimalStatus
    var body: some View {
        let animals = store.herd.records(farmID: farmID, status: status).sorted {
            ($0.disposition?.date ?? .distantPast) > ($1.disposition?.date ?? .distantPast)
        }
        List {
            if animals.isEmpty { ContentUnavailableView("No records", systemImage: "archivebox") }
            ForEach(animals) { pig in
                if let record = pig.disposition {
                    NavigationLink { PigDetail(id: pig.id) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(pig.tag).font(.headline)
                            DispositionRow(record: record)
                        }.padding(.vertical, 4)
                    }
                }
            }
        }.navigationTitle(status == .sold ? "Sales records" : "Death records")
    }
}

struct AnimalQRView: View {
    let pig: Pig
    private var payload: String { AnimalQR.payload(for: pig.id) }
    private var image: UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cgImage = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(pig.tag).font(.title.bold())
                if let image {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                        .frame(maxWidth: 240).padding(24).background(.white)
                        .accessibilityLabel("QR code for animal " + pig.tag)
                } else { Text("QR code unavailable").foregroundStyle(.secondary) }
                Text(payload).font(.caption.monospaced()).textSelection(.enabled)
                ShareLink(item: payload) { Label("Share identifier", systemImage: "square.and.arrow.up") }
                Text("The code contains only a local record identifier. It works when the corresponding record exists on the receiving device; Android QR compatibility is not established.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(24)
        }.navigationTitle("Animal QR code")
    }
}

struct AnimalLookupView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var payload = ""
    @State private var scanned = false
    @State private var camera = false
    @State private var cameraError: String?
    var body: some View {
        Form {
            Section("QR identifier") {
                TextField("Paste local QR identifier", text: $payload).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button("Find animal") { scanned = true }
                Button { requestCamera() } label: { Label("Scan QR with camera", systemImage: "qrcode.viewfinder") }
                if let cameraError { Text(cameraError).font(.caption).foregroundStyle(.secondary) }
            }
            if scanned {
                Section("Result") {
                    if let pig = store.herd.animal(forQR: payload) {
                        NavigationLink { PigDetail(id: pig.id) } label: { LabeledContent(pig.tag, value: pig.status.rawValue) }
                    } else { Text("No matching local animal. Check the QR identifier.").foregroundStyle(.secondary) }
                }
            }
        }.navigationTitle("Animal lookup").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .onChange(of: payload) { _, _ in scanned = false }
            .sheet(isPresented: $camera) {
                NavigationStack {
                    LocalQRScanner { code in
                        payload = code
                        camera = false
                    } onError: { message in
                        cameraError = message
                        camera = false
                    }
                    .navigationTitle("Scan QR").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { camera = false } } }
                }
            }
    }
    private func requestCamera() {
        guard DataScannerViewController.isSupported else {
            cameraError = "Camera scanning is unsupported here. Paste the identifier instead."
            return
        }
        Task { @MainActor in
            let allowed: Bool
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: allowed = true
            case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
            default: allowed = false
            }
            guard allowed, DataScannerViewController.isAvailable else {
                cameraError = "Camera unavailable or permission denied. Paste the identifier instead."
                return
            }
            cameraError = nil
            camera = true
        }
    }
}

struct LocalQRScanner: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onError: (String) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])], qualityLevel: .balanced, recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false, isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        do { try scanner.startScanning() }
        catch { let message = error.localizedDescription; Task { @MainActor in onError(message) } }
        return scanner
    }
    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) { uiViewController.stopScanning() }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let parent: LocalQRScanner
        private var completed = false
        init(parent: LocalQRScanner) { self.parent = parent }
        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !completed else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue {
                    completed = true
                    dataScanner.stopScanning()
                    parent.onCode(value)
                    return
                }
            }
        }
        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            guard !completed else { return }
            completed = true
            parent.onError("Camera scanning became unavailable. Paste the identifier instead.")
        }
    }
}


struct FarmCostsView: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var kind: FarmCostKind?
    @State private var filter: FarmCostKind?
    private var records: [FarmCost] {
        store.herd.costs.filter { $0.farmID == farmID && (filter == nil || $0.kind == filter) }
            .sorted {
                if $0.date != $1.date { return $0.date > $1.date }
                return $0.id.uuidString < $1.id.uuidString
            }
    }
    var body: some View {
        List {
            Section("Add record") {
                ForEach(FarmCostKind.allCases) { item in
                    Button { kind = item } label: { Label(item.rawValue, systemImage: "plus.circle") }
                }
            }
            Section("History") {
                Picker("Type", selection: $filter) {
                    Text("All costs").tag(nil as FarmCostKind?)
                    ForEach(FarmCostKind.allCases) { item in Text(item.rawValue).tag(Optional(item)) }
                }
                if records.isEmpty { Text("No cost records").foregroundStyle(.secondary) }
                ForEach(records) { cost in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(cost.description).font(.headline)
                        LabeledContent(cost.kind.rawValue, value: cost.amountTZS.formatted() + " TZS")
                        Text(cost.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        if let supplier = cost.supplier { LabeledContent("Supplier", value: supplier) }
                        if let notes = cost.notes { Text(notes).font(.caption).foregroundStyle(.secondary) }
                    }.font(.subheadline).padding(.vertical, 4)
                }
            }
        }.navigationTitle("Farm costs")
            .sheet(item: $kind) { item in NavigationStack { FarmCostForm(farmID: farmID, kind: item) } }
    }
}

struct FarmCostForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let farmID: UUID
    let kind: FarmCostKind
    @State private var date = Date.now
    @State private var description = "", amount = "", supplier = "", notes = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section(kind.rawValue) {
                LabeledContent("Farm", value: store.herd.farm(id: farmID)?.name ?? "Unknown farm")
                DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                TextField("Description", text: $description)
                TextField("Cost (whole TZS)", text: $amount).keyboardType(.numberPad)
                TextField("Supplier (optional)", text: $supplier)
                TextField("Notes (optional)", text: $notes, axis: .vertical).lineLimit(2...4)
            }
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Record a purchase once. Use other expense only for separate costs; do not enter the same cost in both categories. No payment is processed.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("Record " + kind.rawValue.lowercased()).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            guard let value = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidFarmCost }
            try store.recordCost(FarmCost(farmID: farmID, date: date, kind: kind, description: description, amountTZS: value, supplier: supplier, notes: notes))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct FarmFinanceView: View {
    @Environment(FarmStore.self) private var store
    let farmID: UUID
    @State private var start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: .now)) ?? .now
    @State private var end = Date.now
    @State private var document: FarmReportDocument?
    @State private var exporting = false
    @State private var error: String?
    private var report: FarmFinancialReport? {
        try? store.herd.financialReport(farmID: farmID, start: start, end: end)
    }
    var body: some View {
        List {
            Section("Report period (inclusive)") {
                DatePicker("From", selection: $start, in: ...Date.now, displayedComponents: .date)
                DatePicker("To", selection: $end, in: ...Date.now, displayedComponents: .date)
            }
            if let report {
                Section("Recorded totals (TZS)") {
                    LabeledContent("Animal sales", value: report.sales.formatted())
                    LabeledContent("Purchases", value: report.purchases.formatted())
                    LabeledContent("Other expenses", value: report.expenses.formatted())
                    LabeledContent("Total costs", value: report.totalCosts.formatted())
                    LabeledContent("Recorded balance", value: report.recordedBalance.formatted()).fontWeight(.semibold)
                }
                Section("Transactions") {
                    if report.entries.isEmpty { Text("No transactions in this period").foregroundStyle(.secondary) }
                    ForEach(report.entries) { entry in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(entry.description).font(.headline)
                            LabeledContent(entry.kind.rawValue, value: entry.amountTZS.formatted() + " TZS")
                            Text(entry.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        }.font(.subheadline)
                    }
                }
                Section {
                    Button { prepareExport(report) } label: { Label("Export PDF report", systemImage: "doc.richtext") }
                }
            } else {
                Text("Choose a valid report period.").foregroundStyle(.secondary)
            }
            Section { Text("Recorded balance is sales minus purchases and other expenses, not accounting profit. Only explicitly entered costs are included; veterinary costs entered on health records are not automatically imported.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("Financial summary")
            .fileExporter(isPresented: $exporting, document: document, contentType: .pdf, defaultFilename: "PigFarm-financial-report") { result in
                if case let .failure(failure) = result { error = failure.localizedDescription }
            }
    }
    private func prepareExport(_ report: FarmFinancialReport) {
        error = nil
        document = FarmReportDocument(data: FarmReportPDF.render(farmName: store.herd.farm(id: farmID)?.name ?? "Farm", report: report))
        exporting = true
    }
}

struct FarmReportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.pdf] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum FarmReportPDF {
    @MainActor static func render(farmName: String, report: FarmFinancialReport) -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let date = DateFormatter()
        date.dateStyle = .medium
        date.timeStyle = .none
        let period = date.string(from: report.start) + " – " + date.string(from: report.end)
        func short(_ text: String, limit: Int = 120) -> String {
            let singleLine = text.components(separatedBy: .newlines).joined(separator: " ")
            return singleLine.count > limit ? String(singleLine.prefix(limit)) + "…" : singleLine
        }
        return renderer.pdfData { context in
            var page = 0
            var y: CGFloat = 0
            func draw(_ text: String, at x: CGFloat, y: CGFloat, width: CGFloat, size: CGFloat = 11, bold: Bool = false, color: UIColor = .black, alignment: NSTextAlignment = .left, height: CGFloat = 36) {
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = alignment
                paragraph.lineBreakMode = .byTruncatingTail
                let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
                (text as NSString).draw(in: CGRect(x: x, y: y, width: width, height: height), withAttributes: [
                    .font: font, .foregroundColor: color, .paragraphStyle: paragraph
                ])
            }
            func startPage() {
                context.beginPage()
                page += 1
                draw("PigFarm | Financial report", at: 36, y: 34, width: 523, size: 20, bold: true)
                draw(short(farmName), at: 36, y: 64, width: 523, size: 14, bold: true)
                draw(period + " · TZS", at: 36, y: 86, width: 523, color: .darkGray)
                draw("Local prototype · Page " + String(page), at: 36, y: 805, width: 523, size: 9, color: .darkGray)
                y = 120
            }
            func total(_ label: String, _ amount: Decimal, bold: Bool = false) {
                draw(label, at: 36, y: y, width: 300, bold: bold)
                draw(amount.formatted(), at: 336, y: y, width: 223, bold: bold, alignment: .right)
                y += 23
            }
            func tableHeader() {
                draw("Date / Type", at: 36, y: y, width: 130, bold: true)
                draw("Description", at: 170, y: y, width: 228, bold: true)
                draw("Amount (TZS)", at: 402, y: y, width: 157, bold: true, alignment: .right)
                y += 25
            }
            startPage()
            total("Animal sales", report.sales)
            total("Purchases", report.purchases)
            total("Other expenses", report.expenses)
            total("Total costs", report.totalCosts)
            total("Recorded balance", report.recordedBalance, bold: true)
            draw("Recorded sales minus explicitly entered costs. Not accounting profit.", at: 36, y: y + 8, width: 523, size: 10, color: .darkGray)
            y += 42
            tableHeader()
            if report.entries.isEmpty { draw("No transactions in this period.", at: 36, y: y, width: 523) }
            for entry in report.entries {
                if y + 38 > 783 { startPage(); tableHeader() }
                draw(date.string(from: entry.date), at: 36, y: y, width: 130, size: 10)
                draw(entry.kind.rawValue, at: 36, y: y + 13, width: 130, size: 10, color: .darkGray)
                draw(short(entry.description), at: 170, y: y, width: 228, height: 30)
                draw(entry.amountTZS.formatted(), at: 402, y: y, width: 157, alignment: .right)
                y += 38
            }
        }
    }
}


struct MarketplaceView: View {
    @Environment(\.demoLanguage) private var language
    @Environment(FarmStore.self) private var store
    @State private var query = ""
    @State private var quantities: [String: Int] = [:]
    @State private var checkout = false
    @State private var addListing = false
    @State private var showOrders = false
    private var products: [MarketProduct] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return MarketProduct.catalog.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) || $0.category.localizedCaseInsensitiveContains(term) }
    }
    var body: some View {
        List {
            Section {
                Label("Simulation only — no real marketplace or payments", systemImage: "info.circle")
                    .font(.subheadline).foregroundStyle(.secondary)
                NavigationLink { MyAnimalListingsView() } label: {
                    LabeledContent("My listings", value: store.herd.availableListings.count.formatted())
                }
                Button { addListing = true } label: { Label("List an animal", systemImage: "plus.circle") }
                Button { showOrders = true } label: { Label("Demo order history", systemImage: "clock") }
            }
            Section("Sample product catalog") {
                if products.isEmpty { Text("No matching products").foregroundStyle(.secondary) }
                ForEach(products) { product in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: product.symbol).font(.title2).foregroundStyle(Palette.green)
                                .frame(width: 48, height: 48)
                                .background(Palette.lime.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(product.name).font(.headline)
                                Text(product.category).font(.caption).foregroundStyle(.secondary)
                                Text(product.priceTZS.formatted() + " TZS").font(.subheadline.bold())
                                Text("\(store.herd.availableStock(for: product)) demo units available").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        let count = quantities[product.id, default: 0]
                        let available = store.herd.availableStock(for: product)
                        HStack {
                            Button { setQuantity(max(0, count - 1), for: product.id) } label: { Image(systemName: "minus.circle") }
                                .accessibilityLabel("Remove one " + product.name).disabled(count == 0)
                            Text("In cart: \(count)").font(.subheadline.monospacedDigit())
                            Button { setQuantity(count + 1, for: product.id) } label: { Image(systemName: "plus.circle.fill") }
                                .accessibilityLabel("Add one " + product.name).disabled(count >= available)
                        }.buttonStyle(.borderless)
                    }.padding(.vertical, 5)
                }
            }
        }.navigationTitle(language.text("Marketplace", "Soko"))
            .searchable(text: $query, prompt: "Search sample products")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { checkout = true } label: { Label("Cart (\(quantities.values.reduce(0, +)))", systemImage: "cart") }
                        .disabled(quantities.isEmpty)
                }
            }
            .sheet(isPresented: $checkout) { NavigationStack { DemoCheckoutView(quantities: $quantities) } }
            .sheet(isPresented: $addListing) { NavigationStack { AnimalListingForm() } }
            .sheet(isPresented: $showOrders) { NavigationStack { DemoOrderHistoryView() } }
    }
    private func setQuantity(_ quantity: Int, for id: String) {
        if quantity > 0 { quantities[id] = quantity } else { quantities.removeValue(forKey: id) }
    }
}

struct MyAnimalListingsView: View {
    @Environment(FarmStore.self) private var store
    @State private var add = false
    @State private var removing: UUID?
    @State private var error: String?
    var body: some View {
        List {
            Section { Text("Listings stay on this device. They are not published and do not sell animals. Record an actual sale separately in the animal profile.").font(.caption).foregroundStyle(.secondary) }
            Section("Available listings") {
                if store.herd.availableListings.isEmpty { Text("No available listings").foregroundStyle(.secondary) }
                ForEach(store.herd.availableListings) { listing in
                    if let pig = store.herd.pigs.first(where: { $0.id == listing.pigID }) {
                        VStack(alignment: .leading, spacing: 8) {
                            NavigationLink { PigDetail(id: pig.id) } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(pig.tag + " · " + pig.breed).font(.headline)
                                    Text(listing.priceTZS.formatted() + " TZS").font(.subheadline.bold())
                                    Text(listing.description).font(.subheadline)
                                    Text(listing.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Button("Remove listing", role: .destructive) { removing = listing.id }.buttonStyle(.borderless)
                        }.padding(.vertical, 4)
                    }
                }
            }
            let archived = store.herd.listings.filter { item in !store.herd.availableListings.contains(where: { $0.id == item.id }) }
            if !archived.isEmpty {
                Section("Unavailable listings") {
                    ForEach(archived) { listing in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(store.herd.pigs.first(where: { $0.id == listing.pigID })?.tag ?? "Unavailable animal").font(.headline)
                            Text("Animal no longer active").font(.caption).foregroundStyle(.secondary)
                            Text(listing.priceTZS.formatted() + " TZS")
                            Button("Remove listing", role: .destructive) { removing = listing.id }.buttonStyle(.borderless)
                        }
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("My listings")
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Add listing", systemImage: "plus") } } }
            .sheet(isPresented: $add) { NavigationStack { AnimalListingForm() } }
            .confirmationDialog("Remove this local listing?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { id in
                Button("Remove", role: .destructive) {
                    do { try store.removeListing(id: id) } catch { self.error = error.localizedDescription }
                    removing = nil
                }
                Button("Cancel", role: .cancel) { removing = nil }
            }
    }
}

struct AnimalListingForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var pigID: UUID?
    @State private var amount = "", description = ""
    @State private var error: String?
    private var eligible: [Pig] {
        store.herd.records(status: .active).filter { pig in !store.herd.listings.contains(where: { $0.pigID == pig.id }) }
    }
    var body: some View {
        Form {
            Section("Animal listing") {
                Picker("Animal", selection: $pigID) {
                    Text("Select an animal").tag(nil as UUID?)
                    ForEach(eligible) { pig in Text(pig.tag + " · " + pig.breed).tag(Optional(pig.id)) }
                }
                if eligible.isEmpty { Text("No unlisted active animals").foregroundStyle(.secondary) }
                TextField("Price (whole TZS)", text: $amount).keyboardType(.numberPad)
                TextField("Description", text: $description, axis: .vertical).lineLimit(3...6)
            }
            Section { Text("This is a local draft listing. Nothing is sent to a server or shared with other users.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("List animal").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold).disabled(eligible.isEmpty) }
            }
    }
    private func save() {
        do {
            guard let pigID, let price = Int64(amount.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw FarmError.invalidListing }
            try store.addListing(AnimalListing(pigID: pigID, priceTZS: price, description: description))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoCheckoutView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var quantities: [String: Int]
    @State private var error: String?
    @State private var confirm = false
    private var lines: [MarketOrderLine]? { try? store.herd.orderPreview(quantities: quantities) }
    var body: some View {
        List {
            Section("Cart") {
                if quantities.isEmpty { Text("Cart is empty").foregroundStyle(.secondary) }
                ForEach(quantities.keys.sorted(), id: \.self) { id in
                    if let product = MarketProduct.catalog.first(where: { $0.id == id }) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(product.name).font(.headline)
                            LabeledContent("Quantity", value: String(quantities[id, default: 0]))
                            LabeledContent("Unit price", value: product.priceTZS.formatted() + " TZS")
                            Button("Remove", role: .destructive) { quantities.removeValue(forKey: id) }.buttonStyle(.borderless)
                        }
                    }
                }
            }
            if let lines {
                Section("Order summary") {
                    LabeledContent("Subtotal (TZS)", value: lines.reduce(Decimal.zero) { $0 + $1.total }.formatted())
                    LabeledContent("Shipping / tax", value: "Not simulated")
                    LabeledContent("Demo total (TZS)", value: lines.reduce(Decimal.zero) { $0 + $1.total }.formatted()).fontWeight(.semibold)
                }
                Section { Button("Place demo order") { confirm = true } }
            } else if !quantities.isEmpty {
                Text("Cart is unavailable. Remove items and check current stock.").foregroundStyle(.secondary)
            }
            Section { Text("No money is collected, no shipment is arranged, and no financial record is created.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("Demo checkout").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .confirmationDialog("Save simulated order?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Confirm demo order", action: place)
                Button("Cancel", role: .cancel) {}
            }
    }
    private func place() {
        do {
            try store.placeDemoOrder(quantities: quantities)
            quantities.removeAll()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoOrderHistoryView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List {
            if store.herd.marketOrders.isEmpty { ContentUnavailableView("No demo orders", systemImage: "cart") }
            ForEach(Array(store.herd.marketOrders.reversed())) { order in
                Section {
                    ForEach(order.lines) { line in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(line.name).font(.headline)
                            LabeledContent("\(line.quantity) × \(line.unitPriceTZS.formatted()) TZS", value: line.total.formatted() + " TZS")
                        }.font(.subheadline)
                    }
                    LabeledContent("Demo total", value: order.total.formatted() + " TZS").fontWeight(.semibold)
                } header: {
                    Text(order.date.formatted(date: .abbreviated, time: .shortened) + " · Simulated")
                }
            }
        }.navigationTitle("Demo orders").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
    }
}


private struct DemoLanguageKey: EnvironmentKey {
    static let defaultValue: DemoLanguage = .english
}
extension EnvironmentValues {
    var demoLanguage: DemoLanguage {
        get { self[DemoLanguageKey.self] }
        set { self[DemoLanguageKey.self] = newValue }
    }
}

struct DemoSessionRoot: View {
    @Environment(FarmStore.self) private var store
    var body: some View {
        let preferences = store.herd.demoPreferences
        Group {
            if preferences.isSessionActive || store.loadWarning != nil {
                RootView()
            } else {
                DemoEntryView(preferences: preferences)
            }
        }
        .environment(\.demoLanguage, preferences.language)
        .environment(\.locale, preferences.language.locale)
    }
}

struct DemoEntryView: View {
    @Environment(FarmStore.self) private var store
    let preferences: DemoPreferences
    @State private var language: DemoLanguage
    @State private var step: Int
    @State private var name: String
    @State private var role: String
    @State private var error: String?

    init(preferences: DemoPreferences) {
        self.preferences = preferences
        _language = State(initialValue: preferences.language)
        _step = State(initialValue: preferences.hasCompletedOnboarding ? 2 : 0)
        _name = State(initialValue: preferences.profile?.displayName ?? "")
        _role = State(initialValue: preferences.profile?.farmRole ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Label("PigFarm", systemImage: "leaf.fill")
                        .font(.largeTitle.bold()).foregroundStyle(Palette.green)
                        .accessibilityAddTraits(.isHeader)
                    Picker(language.text("Language", "Lugha"), selection: $language) {
                        ForEach(DemoLanguage.allCases) { item in Text(item.title).tag(item) }
                    }.pickerStyle(.segmented)
                    if step == 0 {
                        intro(icon: "tag", title: language.text("Know your herd", "Fahamu kundi lako"), message: language.text("Register animals and follow health, weight and reproduction records.", "Sajili wanyama na fuatilia rekodi za afya, uzito na uzazi."))
                    } else if step == 1 {
                        intro(icon: "chart.bar", title: language.text("Manage your farm", "Simamia shamba lako"), message: language.text("Organize farm rooms, record costs and export local reports.", "Panga vyumba vya shamba, rekodi gharama na hamisha ripoti za ndani."))
                    } else {
                        intro(icon: "person.crop.circle", title: language.text("Enter demo workspace", "Ingia kwenye eneo la majaribio"), message: language.text("Create a local display profile. No password or online account is required.", "Unda wasifu wa ndani. Hakuna nenosiri wala akaunti ya mtandaoni inayohitajika."))
                        VStack(alignment: .leading, spacing: 12) {
                            TextField(language.text("Display name", "Jina la kuonyesha"), text: $name)
                                .textContentType(.nickname).textFieldStyle(.roundedBorder)
                            TextField(language.text("Farm role (optional)", "Jukumu shambani (si lazima)"), text: $role)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                    if let error { Text(error).foregroundStyle(.red) }
                    if step < 2 {
                        Button(language.text("Next", "Endelea")) { step += 1 }
                            .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                        Button(language.text("Skip introduction", "Ruka utangulizi")) { step = 2 }
                            .frame(maxWidth: .infinity)
                    } else {
                        Button(language.text("Enter demo", "Ingia kwenye majaribio")) {
                            enter(name: name, role: role)
                        }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                        Button(language.text("Use sample profile", "Tumia wasifu wa mfano")) {
                            enter(name: language.text("Demo Farmer", "Mkulima wa Mfano"), role: "")
                        }.frame(maxWidth: .infinity)
                    }
                    Text(language.text("Local simulation only. Signing in or out does not secure, isolate or delete farm records. Use fictional profile information.", "Ni majaribio ya ndani tu. Kuingia au kutoka hakulindi, hakutengi wala kufuta rekodi za shamba. Tumia taarifa za mfano."))
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(24)
            }
            .navigationTitle(language.text("Welcome", "Karibu"))
            .navigationBarTitleDisplayMode(.inline)
        }.environment(\.locale, language.locale)
    }

    private func intro(icon: String, title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.system(size: 44)).foregroundStyle(Palette.green).accessibilityHidden(true)
            Text(title).font(.title.bold()).accessibilityAddTraits(.isHeader)
            Text(message).font(.body).foregroundStyle(.secondary)
        }
    }

    private func enter(name: String, role: String) {
        do {
            try store.enterDemo(profile: DemoProfile(displayName: name, farmRole: role), language: language)
        } catch FarmError.invalidDemoProfile {
            error = language.text("Enter a display name.", "Weka jina la kuonyesha.")
        } catch { self.error = error.localizedDescription }
    }
}

struct DemoSettingsView: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.demoLanguage) private var language
    @State private var edit = false
    @State private var confirmLeave = false
    @State private var error: String?
    var body: some View {
        List {
            Section(language.text("Profile", "Wasifu")) {
                if let profile = store.herd.demoPreferences.profile {
                    LabeledContent(language.text("Name", "Jina"), value: profile.displayName)
                    if let role = profile.farmRole {
                        LabeledContent(language.text("Farm role", "Jukumu shambani"), value: role)
                    }
                    Button(language.text("Edit profile", "Hariri wasifu")) { edit = true }
                } else {
                    Text(language.text("No local profile", "Hakuna wasifu wa ndani")).foregroundStyle(.secondary)
                }
            }
            Section(language.text("Preferences", "Mapendeleo")) {
                Picker(language.text("Language", "Lugha"), selection: Binding(
                    get: { store.herd.demoPreferences.language },
                    set: { value in
                        do { try store.setDemoLanguage(value); error = nil }
                        catch { self.error = error.localizedDescription }
                    }
                )) {
                    ForEach(DemoLanguage.allCases) { item in Text(item.title).tag(item) }
                }
                Text(language.text("Language applies to onboarding, profile, settings, main tabs and selected dashboard labels. Detailed forms and errors remain in English.", "Lugha inatumika kwenye utangulizi, wasifu, mipangilio, vichupo vikuu na baadhi ya maandishi ya dashibodi. Fomu za kina na ujumbe wa makosa hubaki kwa Kiingereza."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(language.text("About this demo", "Kuhusu majaribio haya")) {
                LabeledContent(language.text("Version", "Toleo"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.8.0")
                Text(language.text("Records are shared within this installation. Local profiles are not security boundaries. No credentials or backend services are used.", "Rekodi zinashirikiwa ndani ya usakinishaji huu. Wasifu wa ndani hautoi ulinzi wa ufikiaji. Hakuna taarifa za kuingia wala huduma za seva."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Button(language.text("Leave demo", "Toka kwenye majaribio"), role: .destructive) { confirmLeave = true }
                    .disabled(store.loadWarning != nil)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Profile and settings", "Wasifu na mipangilio"))
            .sheet(isPresented: $edit) {
                if let profile = store.herd.demoPreferences.profile {
                    NavigationStack { DemoProfileForm(profile: profile) }
                }
            }
            .confirmationDialog(language.text("Leave this local session?", "Toka kwenye kipindi hiki cha ndani?"), isPresented: $confirmLeave, titleVisibility: .visible) {
                Button(language.text("Leave demo", "Toka kwenye majaribio"), role: .destructive) {
                    do { try store.leaveDemo() } catch { self.error = error.localizedDescription }
                }
                Button(language.text("Cancel", "Ghairi"), role: .cancel) {}
            } message: {
                Text(language.text("Your profile and farm records remain on this device.", "Wasifu na rekodi za shamba zinabaki kwenye kifaa hiki."))
            }
    }
}

struct DemoProfileForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.demoLanguage) private var language
    @State private var name: String
    @State private var role: String
    @State private var error: String?
    init(profile: DemoProfile) {
        _name = State(initialValue: profile.displayName)
        _role = State(initialValue: profile.farmRole ?? "")
    }
    var body: some View {
        Form {
            Section(language.text("Profile", "Wasifu")) {
                TextField(language.text("Display name", "Jina la kuonyesha"), text: $name)
                TextField(language.text("Farm role (optional)", "Jukumu shambani (si lazima)"), text: $role)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(language.text("Edit profile", "Hariri wasifu")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Ghairi")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Hifadhi")) {
                        do { try store.updateDemoProfile(DemoProfile(displayName: name, farmRole: role)); dismiss() }
                        catch FarmError.invalidDemoProfile { error = language.text("Enter a display name.", "Weka jina la kuonyesha.") }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
    }
}


struct LivestockProceduresView: View {
    @Environment(FarmStore.self) private var store
    let pigID: UUID
    @State private var entry: LivestockProcedureKind?
    private func eligible(_ pig: Pig) -> [LivestockProcedureKind] {
        LivestockProcedureKind.allCases.filter {
            ($0 != .castration || pig.sex == .male) && ($0 != .pregnancyLoss || pig.sex == .female)
        }
    }
    var body: some View {
        if let pig = store.herd.pigs.first(where: { $0.id == pigID }) {
            List {
                if pig.status == .active {
                    Section("Record activity") {
                        ForEach(eligible(pig)) { kind in
                            Button { entry = kind } label: { Label(kind.rawValue, systemImage: "plus.circle") }
                        }
                    }
                }
                Section("History") {
                    if pig.procedures.isEmpty { Text("No procedure or feeding records").foregroundStyle(.secondary) }
                    ForEach(pig.procedures.sorted { $0.date > $1.date }) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.kind.rawValue).font(.headline)
                            Text(item.date, style: .date).font(.caption).foregroundStyle(.secondary)
                            Text(item.description)
                            if let kg = item.feedKg { LabeledContent("Feed (kg)", value: kg.formatted()) }
                        }.font(.subheadline).padding(.vertical, 4)
                    }
                }
                Section { Text("Historical entries only. No procedure instructions, dosage guidance or feeding recommendations.").font(.caption).foregroundStyle(.secondary) }
            }.navigationTitle("Livestock records")
                .sheet(item: $entry) { kind in NavigationStack { LivestockProcedureForm(pig: pig, kind: kind) } }
        } else { ContentUnavailableView("Animal not found", systemImage: "tag") }
    }
}

struct LivestockProcedureForm: View {
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let pig: Pig
    let kind: LivestockProcedureKind
    @State private var date = Date.now
    @State private var description = ""
    @State private var feed = ""
    @State private var error: String?
    var body: some View {
        Form {
            Section("Animal") {
                LabeledContent("Animal ID", value: pig.tag)
                DatePicker("Recorded date", selection: $date, in: Calendar.current.startOfDay(for: pig.birthDate)...Date.now, displayedComponents: .date)
            }
            Section("Recorded details") {
                TextField("Description or observation", text: $description, axis: .vertical).lineLimit(3...5)
                if kind == .feeding { TextField("Recorded feed quantity (kg)", text: $feed).keyboardType(.decimalPad) }
            }
            Section { Text("Enter what has already occurred. This screen does not recommend treatments or procedures.").font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(kind.rawValue).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).fontWeight(.semibold) }
            }
    }
    private func save() {
        do {
            let text = feed.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: Locale.current.decimalSeparator ?? ".", with: ".")
            let kg = kind == .feeding ? Double(text) : nil
            try store.recordProcedure(pig.id, procedure: LivestockProcedure(kind: kind, date: date, description: description, feedKg: kg))
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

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
            Section("Notifications") {
                Button("Enable or refresh notifications") { refresh(requestPermission: true) }
                    .disabled(syncing || store.loadWarning != nil)
                if syncing { ProgressView() }
                if !status.isEmpty { Text(status).font(.caption).foregroundStyle(.secondary) }
                Text("Local notifications are optional. The next 32 future incomplete reminders across all farms are scheduled; open this screen to refresh. Delivery depends on iOS settings.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Pending and overdue") {
                if records.allSatisfy(\.completed) { Text("No pending tasks").foregroundStyle(.secondary) }
                ForEach(records.filter { !$0.completed }) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        reminderLabel(item)
                        Button("Mark complete") {
                            mutate { try store.completeReminder(id: item.id) }
                        }.buttonStyle(.borderless).disabled(syncing)
                        Button("Remove", role: .destructive) { removing = item.id }.buttonStyle(.borderless).disabled(syncing)
                    }.padding(.vertical, 4)
                }
            }
            Section("Completed") {
                if !records.contains(where: \.completed) { Text("No completed tasks").foregroundStyle(.secondary) }
                ForEach(records.filter(\.completed)) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        reminderLabel(item)
                        Button("Remove", role: .destructive) { removing = item.id }.buttonStyle(.borderless).disabled(syncing)
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle("Farm reminders")
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Add reminder", systemImage: "plus") }.disabled(syncing) } }
            .sheet(isPresented: $add, onDismiss: { refresh(requestPermission: false) }) {
                NavigationStack { FarmReminderForm(initialFarmID: farmID ?? Farm.demo.id) }
            }
            .onAppear { refresh(requestPermission: false) }
            .confirmationDialog("Remove this reminder?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { id in
                Button("Remove", role: .destructive) { mutate { try store.removeReminder(id: id) }; removing = nil }
                Button("Cancel", role: .cancel) { removing = nil }
            }
    }
    private func reminderLabel(_ item: FarmReminder) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(item.title).font(.headline)
            Text(store.herd.farm(id: item.farmID)?.name ?? "Unknown farm").font(.subheadline)
            Text(item.due.formatted(date: .abbreviated, time: .shortened)).font(.caption)
            if !item.completed && item.due <= .now { Text("Overdue").font(.caption).foregroundStyle(.red) }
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
    @Environment(FarmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var farmID: UUID
    @State private var title = ""
    @State private var due = Date.now.addingTimeInterval(3600)
    @State private var error: String?
    init(initialFarmID: UUID) { _farmID = State(initialValue: initialFarmID) }
    var body: some View {
        Form {
            Picker("Farm", selection: $farmID) {
                ForEach(store.herd.farms) { farm in Text(farm.name).tag(farm.id) }
            }
            TextField("Task title", text: $title)
            DatePicker("Due date and time", selection: $due, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
            if let error { Text(error).foregroundStyle(.red) }
            Section { Text("Choose your own task date. The app does not calculate veterinary schedules.").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("New reminder").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do { try store.addReminder(FarmReminder(farmID: farmID, title: title, due: due)); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
    }
}
