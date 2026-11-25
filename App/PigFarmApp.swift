import SwiftUI
import Observation

@main struct PigFarmApp: App {
    @State private var store = FarmStore()
    var body: some Scene {
        WindowGroup { RootView().environment(store).tint(Palette.green) }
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
enum FarmTab: Hashable { case home, records, health }
struct RootView: View {
    @State private var tab: FarmTab = .home
    @State private var showWarning = false
    @Environment(FarmStore.self) private var store
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { Dashboard(tab: $tab) }.tabItem { Label("Home", systemImage: "house") }.tag(FarmTab.home)
            NavigationStack { RecordsView() }.tabItem { Label("Records", systemImage: "list.bullet.rectangle") }.tag(FarmTab.records)
            NavigationStack { HealthView() }.tabItem { Label("Health", systemImage: "cross.case") }.tag(FarmTab.health)
        }
        .onAppear { showWarning = store.loadWarning != nil }
        .alert("Local storage", isPresented: $showWarning) {
            Button("OK") { }
        } message: { Text(store.loadWarning ?? "") }
    }
}
struct Dashboard: View {
    @Environment(FarmStore.self) private var store
    @Binding var tab: FarmTab
    @State private var add = false
    private var recentActivity: [HealthActivity] { Array(store.herd.healthActivity.prefix(3)) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    Label("DEMO FARM", systemImage: "leaf.fill")
                        .font(.caption.weight(.semibold)).tracking(2).foregroundStyle(Palette.lime)
                    Text("Greenfield Farm").font(.title.bold()).foregroundStyle(.white)
                    Text("Welcome to your farm").font(.subheadline).foregroundStyle(.white)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(store.herd.pigs.count)").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("registered pigs").font(.subheadline)
                    }.foregroundStyle(.white)
                    Capsule().fill(Palette.farmAccent).frame(height: 5).accessibilityHidden(true)
                }.frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20).background(Palette.green, in: RoundedRectangle(cornerRadius: 22))
                Text("Herd overview").font(.title2.bold())
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { metrics }
                    VStack(spacing: 12) { metrics }
                }
                Text("Farm activities").font(.title2.bold())
                Button { add = true } label: { ActionRow(title: "Register an animal", subtitle: "Add a pig to your herd", icon: "plus.circle.fill") }.buttonStyle(.plain)
                Button { tab = .records } label: { ActionRow(title: "Animal records", subtitle: "Browse and manage your herd", icon: "list.bullet.rectangle") }.buttonStyle(.plain)
                Button { tab = .health } label: { ActionRow(title: "Animal health records", subtitle: "Vaccinations, medications and health checks", icon: "cross.case") }.buttonStyle(.plain)
                NavigationLink { ReproductionOverview() } label: {
                    ActionRow(title: "Reproduction", subtitle: "Heat, pregnancy, insemination and litter records", icon: "heart.text.square")
                }.buttonStyle(.plain)
                HStack {
                    Text("Recent activity").font(.title2.bold())
                    Spacer()
                    Button("View all") { tab = .health }.font(.subheadline.weight(.semibold))
                }
                if recentActivity.isEmpty {
                    Text("No health activity recorded yet.").font(.subheadline).foregroundStyle(.secondary)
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
                Text("Independent iOS prototype · Fictional data").font(.caption).foregroundStyle(.secondary)
            }.padding(20)
        }.background(Color(uiColor: .systemGroupedBackground)).navigationTitle("Farm overview")
            .sheet(isPresented: $add) { NavigationStack { RegistrationView() } }
    }
    @ViewBuilder private var metrics: some View {
        Metric(title: "With vaccine record", value: store.herd.vaccinatedCount, icon: "checkmark.shield")
        Metric(title: "No record", value: store.herd.pigs.count - store.herd.vaccinatedCount, icon: "clock")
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
    @Environment(FarmStore.self) private var store
    @State private var query = ""
    @State private var add = false
    @State private var filter: RecordFilter = .all
    var filtered: [Pig] { store.herd.records(matching: query, filter: filter) }
    var body: some View {
        List {
            Section {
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
                        VStack(alignment: .leading, spacing: 5) { Text("Pig ID · \(pig.tag)").font(.headline); Text("\(pig.breed) · \(pig.sex.rawValue)").font(.subheadline).foregroundStyle(.secondary) }
                        Spacer(); Text("\(pig.weight.formatted()) kg").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }.padding(.vertical, 6)
                }
            }
        }.navigationTitle("Animal records").searchable(text: $query, prompt: "Search tag, breed or source")
            .toolbar { ToolbarItem(placement: .primaryAction) { Button { add = true } label: { Label("Register animal", systemImage: "plus") } } }
            .sheet(isPresented: $add) { NavigationStack { RegistrationView() } }
    }
}
struct PigDetail: View {
    @Environment(FarmStore.self) private var store
    let id: UUID
    private enum Entry: String, Identifiable {
        case vaccination, medication, deworming, check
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
                        LabeledContent("Gender", value: pig.sex.rawValue)
                        LabeledContent("Weight (kg)", value: pig.weight.formatted())
                        LabeledContent("Date of birth", value: pig.birthDate.formatted(date: .abbreviated, time: .omitted))
                        LabeledContent("Age", value: ageLabel(for: pig))
                    }.padding(.vertical, 8)
                }
                Section {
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
                }
                if pig.sex == .female {
                    Section("Reproduction") {
                        NavigationLink { ReproductionHistory(pigID: pig.id) } label: {
                            LabeledContent("Reproduction records", value: pig.reproduction.count.formatted())
                        }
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
                    }
                }
            }
        } else { ContentUnavailableView("Animal not found", systemImage: "questionmark.folder") }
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
    @State private var sex: Sex = .female
    @State private var birth = Date.now
    @State private var error: String?
    var body: some View {
        Form {
            Section("Basic information") {
                TextField("Animal tag / ID", text: $tag).textInputAutocapitalization(.characters)
                TextField("Breed", text: $breed)
                Picker("Sex", selection: $sex) { ForEach(Sex.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                DatePicker("Birth date", selection: $birth, in: ...Date.now, displayedComponents: .date)
                TextField("Weight (kg)", text: $weight).keyboardType(.decimalPad)
            }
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
            guard let kg = Double(weight) ?? NumberFormatter().number(from: weight)?.doubleValue else { throw FarmError.invalidFields }
            try store.add(Pig(tag: tag, breed: breed, sex: sex, birthDate: birth, weight: kg, source: source, sireTag: sireTag, damTag: damTag, healthNotes: healthNotes)); dismiss()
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
        }.navigationTitle("Animal health")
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
                        Button { entry = kind } label: { Label(kind.rawValue, systemImage: "plus.circle") }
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
