import Foundation

enum Sex: String, Codable, CaseIterable, Sendable { case female = "Female", male = "Male" }
struct Vaccination: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var date: Date
    var notes: String
    var expiryDate: Date? = nil
    var quantityML: Double? = nil
    var withdrawalDays: Int? = nil
    var reason: String? = nil
    var vetName: String? = nil
    var vetPhone: String? = nil
    var costTZS: Double? = nil
}
struct Medication: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var drug: String
    var disease: String
    var date: Date
    var durationDays: Int? = nil
    var expiryDate: Date? = nil
    var quantityML: Double? = nil
    var withdrawalDays: Int? = nil
    var vetName: String? = nil
    var vetPhone: String? = nil
}
struct Deworming: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var drug: String
}
struct HealthCheck: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var symptoms: String
    var temperatureC: Double? = nil
    var comment: String? = nil
}
struct HealthActivity: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable { case vaccination = "Vaccination", medication = "Medication", deworming = "Deworming", check = "Health check" }
    let id: UUID
    let pigID: UUID
    let tag: String
    let date: Date
    let kind: Kind
    let summary: String
}
enum ReproductionKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case heatDetection = "Heat detection"
    case pregnancyCheck = "Pregnancy check"
    case insemination = "Insemination"
    case farrowing = "Farrowing"
    case weaning = "Weaning"
    var id: String { rawValue }
}

enum ReproductionDetails: Codable, Equatable, Sendable {
    case heatDetection(onHeat: Bool)
    case pregnancyCheck(pregnant: Bool)
    case insemination(type: String, boarID: String?, source: String?, sourcePhone: String?)
    case farrowing(alive: Int, dead: Int, mummified: Int, averageWeightKg: Double?)
    case weaning(piglets: Int, breed: String, crossBreed: String?)

    var kind: ReproductionKind {
        switch self {
        case .heatDetection: .heatDetection
        case .pregnancyCheck: .pregnancyCheck
        case .insemination: .insemination
        case .farrowing: .farrowing
        case .weaning: .weaning
        }
    }

    func validated() throws -> Self {
        func cleaned(_ text: String?) -> String? {
            guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            return value
        }
        switch self {
        case .heatDetection, .pregnancyCheck: return self
        case let .insemination(type, boarID, source, phone):
            guard let type = cleaned(type) else { throw FarmError.invalidReproduction }
            return .insemination(type: type, boarID: cleaned(boarID), source: cleaned(source), sourcePhone: cleaned(phone))
        case let .farrowing(alive, dead, mummified, weight):
            guard alive >= 0, dead >= 0, mummified >= 0, alive > 0 || dead > 0 || mummified > 0 else { throw FarmError.invalidLitter }
            if let weight, !weight.isFinite || weight <= 0 { throw FarmError.invalidLitter }
            return self
        case let .weaning(piglets, breed, crossBreed):
            guard piglets > 0, let breed = cleaned(breed) else { throw FarmError.invalidLitter }
            return .weaning(piglets: piglets, breed: breed, crossBreed: cleaned(crossBreed))
        }
    }
}
struct ReproductionRecord: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var details: ReproductionDetails
}
struct Farm: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var type: String
    var country: String
    var region: String
    var location: String
    var employees: Int
    var managerName: String? = nil
    var managerPhone: String? = nil
    var rooms: [FarmRoom] = []

    static var demo: Farm {
        Farm(id: UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1)), name: "Greenfield Farm", type: "Pig farming", country: "Tanzania", region: "Demo region", location: "Demo location", employees: 0)
    }
}
struct FarmRoom: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
}
struct AnimalMovement: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var fromFarmID: UUID
    var fromRoomID: UUID?
    var toFarmID: UUID
    var toRoomID: UUID?
}
enum AnimalStatus: String, CaseIterable, Codable, Sendable {
    case active = "Active", sold = "Sold", deceased = "Deceased"
}

enum DispositionDetails: Codable, Equatable, Sendable {
    case sale(amountTZS: Int64, reason: String, details: String?, buyerName: String?, buyerPhone: String?)
    case death(type: String, disease: String?, reason: String)

    var status: AnimalStatus {
        switch self {
        case .sale: .sold
        case .death: .deceased
        }
    }

    func validated() throws -> Self {
        func clean(_ text: String?) -> String? {
            guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            return value
        }
        switch self {
        case let .sale(amount, reason, details, name, phone):
            guard amount >= 0, let reason = clean(reason) else { throw FarmError.invalidDisposition }
            return .sale(amountTZS: amount, reason: reason, details: clean(details), buyerName: clean(name), buyerPhone: clean(phone))
        case let .death(type, disease, reason):
            guard let type = clean(type), let reason = clean(reason) else { throw FarmError.invalidDisposition }
            return .death(type: type, disease: clean(disease), reason: reason)
        }
    }
}

struct AnimalDisposition: Codable, Equatable, Sendable {
    var date: Date
    var details: DispositionDetails
}

enum AnimalQR {
    private static let prefix = "pigfarm:v1:"
    static func payload(for id: UUID) -> String { prefix + id.uuidString.lowercased() }
    static func animalID(from payload: String) -> UUID? {
        let text = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.hasPrefix(prefix) else { return nil }
        let value = String(text.dropFirst(prefix.count))
        guard value.count == 36, let id = UUID(uuidString: value) else { return nil }
        return id
    }
}

struct FarmStatistics: Equatable, Sendable {
    let animals: Int
    let active: Int
    let sold: Int
    let deceased: Int
    let totalSalesTZS: Decimal
    let female: Int
    let male: Int
    let assignedToRoom: Int
    let vaccinationRecords: Int
    let medicationRecords: Int
    let dewormingRecords: Int
    let healthChecks: Int
    let reproductionRecords: Int
}
struct WeightRecord: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var kilograms: Double
    var notes: String? = nil
}

struct AnimalProfileUpdate: Equatable, Sendable {
    var breed: String
    var source: String?
    var sireTag: String?
    var damTag: String?
    var healthNotes: String?
}

enum LivestockProcedureKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case castration = "Castration"
    case ironInjection = "Iron injection"
    case tailProcedure = "Tail procedure"
    case pregnancyLoss = "Pregnancy loss"
    case feeding = "Feeding"
    var id: String { rawValue }
}

struct LivestockProcedure: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var kind: LivestockProcedureKind
    var date: Date
    var description: String
    var feedKg: Double? = nil
}

struct FarmReminder: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var farmID: UUID
    var title: String
    var due: Date
    var completed = false
}

struct Pig: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var tag: String
    var breed: String
    var sex: Sex
    var birthDate: Date
    var weight: Double
    var vaccinations: [Vaccination] = []
    var source: String? = nil
    var sireTag: String? = nil
    var damTag: String? = nil
    var healthNotes: String? = nil
    // Optional storage preserves decoding of pre-medication JSON records.
    var medicationRecords: [Medication]? = nil
    var medications: [Medication] { medicationRecords ?? [] }
    var dewormingRecords: [Deworming]? = nil
    var healthCheckRecords: [HealthCheck]? = nil
    var dewormings: [Deworming] { dewormingRecords ?? [] }
    var healthChecks: [HealthCheck] { healthCheckRecords ?? [] }
    var reproductionRecords: [ReproductionRecord]? = nil
    var reproduction: [ReproductionRecord] { reproductionRecords ?? [] }
    var farmID: UUID? = nil
    var roomID: UUID? = nil
    var movementRecords: [AnimalMovement]? = nil
    var movements: [AnimalMovement] { movementRecords ?? [] }
    var assignedFarmID: UUID { farmID ?? Farm.demo.id }
    var weightRecords: [WeightRecord]? = nil
    var weights: [WeightRecord] { weightRecords ?? [] }
    var procedureRecords: [LivestockProcedure]? = nil
    var procedures: [LivestockProcedure] { procedureRecords ?? [] }
    var disposition: AnimalDisposition? = nil
    var status: AnimalStatus { disposition?.details.status ?? .active }

    var latestRecordDate: Date {
        var dates = [birthDate]
        dates.append(contentsOf: vaccinations.map(\.date))
        dates.append(contentsOf: medications.map(\.date))
        dates.append(contentsOf: dewormings.map(\.date))
        dates.append(contentsOf: healthChecks.map(\.date))
        dates.append(contentsOf: reproduction.map(\.date))
        dates.append(contentsOf: movements.map(\.date))
        dates.append(contentsOf: weights.map(\.date))
        dates.append(contentsOf: procedures.map(\.date))
        return dates.max() ?? birthDate
    }
}
enum FarmError: LocalizedError, Equatable {
    case invalidFields, duplicateTag, missingPig, futureDate, invalidVaccination, invalidQuantity, invalidWithdrawal, invalidCost, invalidMedication, invalidDuration, invalidDeworming, invalidHealthCheck, invalidTemperature, reproductionRequiresFemale, invalidReproduction, invalidLitter, invalidFarm, duplicateFarm, missingFarm, invalidRoom, duplicateRoom, missingRoom, invalidMovement, invalidProfile, invalidWeight, duplicateWeightDate, invalidDisposition, inactiveAnimal, invalidFarmCost, duplicateCost, invalidReportPeriod, invalidListing, duplicateListing, missingListing, invalidOrder, insufficientStock, invalidDemoProfile, invalidProcedure, duplicateProcedure, invalidReminder, missingReminder, duplicateReminder
    var errorDescription: String? {
        switch self {
        case .invalidFields: "Enter a tag, breed and valid positive weight."
        case .duplicateTag: "An animal with this tag already exists."
        case .missingPig: "This animal no longer exists."
        case .futureDate: "The date cannot be in the future."
        case .invalidVaccination: "Enter a vaccine type and a valid administration date."
        case .invalidQuantity: "Drug quantity must be a positive number."
        case .invalidWithdrawal: "Withdrawal time must be a nonnegative whole number of days."
        case .invalidCost: "Cost must be a nonnegative number."
        case .invalidMedication: "Enter the drug, disease type and a valid record date."
        case .invalidDuration: "Drug duration must be a positive whole number of days."
        case .invalidDeworming: "Enter the drug and a valid record date."
        case .invalidHealthCheck: "Enter observed symptoms and a valid record date."
        case .invalidTemperature: "Enter a positive, finite temperature in Celsius."
        case .reproductionRequiresFemale: "Select a female animal for this record."
        case .invalidReproduction: "Enter the required reproduction details and a valid record date."
        case .invalidLitter: "Enter valid piglet counts, breed and positive weight where applicable."
        case .invalidFarm: "Enter farm name, type, country, region, location and a nonnegative employee count."
        case .duplicateFarm: "A farm with that name already exists."
        case .missingFarm: "The selected farm no longer exists."
        case .invalidRoom: "Enter a room name."
        case .duplicateRoom: "A room with that name already exists on this farm."
        case .missingRoom: "The room does not belong to the selected farm."
        case .invalidMovement: "Choose a different destination and a date on or after the latest movement."
        case .invalidProfile: "Enter a breed and use different tags for the animal and its parents."
        case .invalidWeight: "Enter a positive finite weight and a date on or after birth."
        case .duplicateWeightDate: "A weight has already been recorded for this day."
        case .invalidDisposition: "Enter a valid reason, amount or death type, and a date not before existing records."
        case .inactiveAnimal: "This animal is sold or deceased. Its history is read-only."
        case .invalidFarmCost: "Enter a description and a positive amount in whole Tanzanian shillings."
        case .duplicateCost: "This cost has already been recorded."
        case .invalidReportPeriod: "Choose a start date on or before the end date."
        case .invalidListing: "Choose an active animal and enter a positive price and description."
        case .duplicateListing: "This animal already has a listing."
        case .missingListing: "The listing no longer exists."
        case .invalidOrder: "Choose products and valid quantities."
        case .insufficientStock: "A product no longer has enough simulated stock."
        case .invalidDemoProfile: "Enter a display name."
        case .invalidProcedure: "Enter a valid procedure, description, date and feed quantity where applicable."
        case .duplicateProcedure: "This procedure has already been recorded."
        case .invalidReminder: "Enter a title and a future date for an existing farm."
        case .missingReminder: "The reminder no longer exists."
        case .duplicateReminder: "This reminder already exists."
        }
    }
}
enum FarmCostKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case purchase = "Purchase", expense = "Other expense"
    var id: String { rawValue }
}

struct FarmCost: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var farmID: UUID
    var date: Date
    var kind: FarmCostKind
    var description: String
    var amountTZS: Int64
    var supplier: String? = nil
    var notes: String? = nil
}

struct FarmFinancialEntry: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable { case sale = "Animal sale", purchase = "Purchase", expense = "Other expense" }
    let id: UUID
    let date: Date
    let kind: Kind
    let description: String
    let amountTZS: Int64
}

struct FarmFinancialReport: Equatable, Sendable {
    let farmID: UUID
    let start: Date
    let end: Date
    let entries: [FarmFinancialEntry]

    private func total(_ kind: FarmFinancialEntry.Kind) -> Decimal {
        entries.filter { $0.kind == kind }.reduce(Decimal.zero) { $0 + Decimal($1.amountTZS) }
    }
    var sales: Decimal { total(.sale) }
    var purchases: Decimal { total(.purchase) }
    var expenses: Decimal { total(.expense) }
    var totalCosts: Decimal { purchases + expenses }
    var recordedBalance: Decimal { sales - totalCosts }
}

struct AnimalListing: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var pigID: UUID
    var priceTZS: Int64
    var description: String
    var date: Date = .now
}

struct MarketProduct: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let category: String
    let priceTZS: Int64
    let stock: Int
    let symbol: String

    static let catalog = [
        MarketProduct(id: "feed", name: "Sample pig feed", category: "Feed", priceTZS: 30_000, stock: 20, symbol: "shippingbox"),
        MarketProduct(id: "feeder", name: "Sample feed trough", category: "Equipment", priceTZS: 45_000, stock: 8, symbol: "tray"),
        MarketProduct(id: "waterer", name: "Sample water container", category: "Equipment", priceTZS: 25_000, stock: 12, symbol: "drop"),
        MarketProduct(id: "bedding", name: "Sample bedding", category: "Supplies", priceTZS: 15_000, stock: 16, symbol: "leaf")
    ]
}

struct MarketOrderLine: Codable, Equatable, Sendable, Identifiable {
    let productID: String
    let name: String
    let quantity: Int
    let unitPriceTZS: Int64
    var id: String { productID }
    var total: Decimal { Decimal(quantity) * Decimal(unitPriceTZS) }
}

struct MarketOrder: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    let date: Date
    let lines: [MarketOrderLine]
    var total: Decimal { lines.reduce(Decimal.zero) { $0 + $1.total } }
}

enum DemoLanguage: String, Codable, CaseIterable, Sendable, Identifiable {
    case english = "en"
    case swahili = "sw"
    var id: String { rawValue }
    var title: String { self == .english ? "English" : "Kiswahili" }
    var locale: Locale { Locale(identifier: self == .english ? "en_TZ" : "sw_TZ") }
    func text(_ english: String, _ swahili: String) -> String {
        self == .english ? english : swahili
    }
}

struct DemoProfile: Codable, Equatable, Sendable {
    var displayName: String
    var farmRole: String? = nil

    func validated() throws -> Self {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw FarmError.invalidDemoProfile }
        let role = farmRole?.trimmingCharacters(in: .whitespacesAndNewlines)
        return DemoProfile(displayName: name, farmRole: role == "" ? nil : role)
    }
}

struct DemoPreferences: Codable, Equatable, Sendable {
    var language: DemoLanguage = .english
    private(set) var profile: DemoProfile?
    private(set) var hasCompletedOnboarding = false
    private(set) var isSessionActive = false

    mutating func enter(_ profile: DemoProfile) throws {
        let value = try profile.validated()
        self.profile = value
        hasCompletedOnboarding = true
        isSessionActive = true
    }
    mutating func updateProfile(_ profile: DemoProfile) throws {
        self.profile = try profile.validated()
    }
    mutating func leave() { isSessionActive = false }
}

struct Herd: Codable, Equatable, Sendable {
    private(set) var pigs: [Pig]
    private var farmRecords: [Farm]? = nil
    private var costRecords: [FarmCost]? = nil
    private var listingRecords: [AnimalListing]? = nil
    private var marketOrderRecords: [MarketOrder]? = nil
    private var demoPreferencesRecord: DemoPreferences? = nil
    private var reminderRecords: [FarmReminder]? = nil
    var reminders: [FarmReminder] { reminderRecords ?? [] }

    mutating func recordProcedure(pigID: UUID, procedure: LivestockProcedure, now: Date = .now, calendar: Calendar = .current) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        let pig = pigs[index]
        guard pig.status == .active else { throw FarmError.inactiveAnimal }
        guard procedure.date <= now else { throw FarmError.futureDate }
        let description = procedure.description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty,
              calendar.startOfDay(for: procedure.date) >= calendar.startOfDay(for: pig.birthDate) else { throw FarmError.invalidProcedure }
        guard procedure.kind != .castration || pig.sex == .male,
              procedure.kind != .pregnancyLoss || pig.sex == .female else { throw FarmError.invalidProcedure }
        if procedure.kind == .feeding {
            guard let kg = procedure.feedKg, kg.isFinite, kg > 0 else { throw FarmError.invalidProcedure }
        } else if procedure.feedKg != nil {
            throw FarmError.invalidProcedure
        }
        guard !pigs.contains(where: { $0.procedures.contains(where: { $0.id == procedure.id }) }) else { throw FarmError.duplicateProcedure }
        var value = procedure
        value.description = description
        pigs[index].procedureRecords = pig.procedures + [value]
    }

    mutating func addReminder(_ reminder: FarmReminder, now: Date = .now) throws {
        let title = reminder.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard farm(id: reminder.farmID) != nil else { throw FarmError.missingFarm }
        guard !title.isEmpty, reminder.due > now, !reminder.completed else { throw FarmError.invalidReminder }
        guard !reminders.contains(where: { $0.id == reminder.id }) else { throw FarmError.duplicateReminder }
        var value = reminder
        value.title = title
        reminderRecords = reminders + [value]
    }

    mutating func completeReminder(id: UUID) throws {
        var values = reminders
        guard let index = values.firstIndex(where: { $0.id == id }) else { throw FarmError.missingReminder }
        values[index].completed = true
        reminderRecords = values
    }

    mutating func removeReminder(id: UUID) throws {
        guard reminders.contains(where: { $0.id == id }) else { throw FarmError.missingReminder }
        reminderRecords = reminders.filter { $0.id != id }
    }

    func pendingReminders(now: Date = .now, limit: Int = 32) -> [FarmReminder] {
        Array(reminders.filter { !$0.completed && $0.due > now && farm(id: $0.farmID) != nil }
            .sorted {
                if $0.due != $1.due { return $0.due < $1.due }
                return $0.id.uuidString < $1.id.uuidString
            }.prefix(max(0, limit)))
    }
    var demoPreferences: DemoPreferences { demoPreferencesRecord ?? DemoPreferences() }

    mutating func enterDemo(profile: DemoProfile, language: DemoLanguage) throws {
        var next = demoPreferences
        try next.enter(profile)
        next.language = language
        demoPreferencesRecord = next
    }
    mutating func updateDemoProfile(_ profile: DemoProfile) throws {
        var next = demoPreferences
        try next.updateProfile(profile)
        demoPreferencesRecord = next
    }
    mutating func setDemoLanguage(_ language: DemoLanguage) {
        var next = demoPreferences
        next.language = language
        demoPreferencesRecord = next
    }
    mutating func leaveDemo() {
        var next = demoPreferences
        next.leave()
        demoPreferencesRecord = next
    }
    var listings: [AnimalListing] { listingRecords ?? [] }
    var marketOrders: [MarketOrder] { marketOrderRecords ?? [] }
    var availableListings: [AnimalListing] {
        listings.filter { listing in pigs.contains { $0.id == listing.pigID && $0.status == .active } }
            .sorted { $0.date > $1.date }
    }

    mutating func addListing(_ listing: AnimalListing, now: Date = .now) throws {
        guard let pig = pigs.first(where: { $0.id == listing.pigID }) else { throw FarmError.missingPig }
        guard pig.status == .active else { throw FarmError.inactiveAnimal }
        guard listing.date <= now else { throw FarmError.futureDate }
        let description = listing.description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard listing.priceTZS > 0, !description.isEmpty else { throw FarmError.invalidListing }
        guard !listings.contains(where: { $0.pigID == listing.pigID || $0.id == listing.id }) else { throw FarmError.duplicateListing }
        var value = listing
        value.description = description
        listingRecords = listings + [value]
    }

    mutating func removeListing(id: UUID) throws {
        guard listings.contains(where: { $0.id == id }) else { throw FarmError.missingListing }
        listingRecords = listings.filter { $0.id != id }
    }

    func availableStock(for product: MarketProduct) -> Int {
        // Orders are simulated and stock is derived from persisted order snapshots.
        var remaining = product.stock
        for order in marketOrders {
            for line in order.lines where line.productID == product.id {
                remaining = max(0, remaining - min(remaining, max(0, line.quantity)))
            }
        }
        return remaining
    }

    func orderPreview(quantities: [String: Int]) throws -> [MarketOrderLine] {
        guard !quantities.isEmpty else { throw FarmError.invalidOrder }
        var lines: [MarketOrderLine] = []
        for (id, quantity) in quantities {
            guard quantity > 0, let product = MarketProduct.catalog.first(where: { $0.id == id }) else { throw FarmError.invalidOrder }
            guard quantity <= availableStock(for: product) else { throw FarmError.insufficientStock }
            lines.append(MarketOrderLine(productID: id, name: product.name, quantity: quantity, unitPriceTZS: product.priceTZS))
        }
        return lines.sorted { $0.productID < $1.productID }
    }

    mutating func placeDemoOrder(quantities: [String: Int], now: Date = .now) throws {
        let lines = try orderPreview(quantities: quantities)
        marketOrderRecords = marketOrders + [MarketOrder(date: now, lines: lines)]
    }
    var costs: [FarmCost] { costRecords ?? [] }

    mutating func recordCost(_ cost: FarmCost, now: Date = .now) throws {
        guard farm(id: cost.farmID) != nil else { throw FarmError.missingFarm }
        guard cost.date <= now else { throw FarmError.futureDate }
        guard !costs.contains(where: { $0.id == cost.id }) else { throw FarmError.duplicateCost }
        func clean(_ text: String?) -> String? {
            guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            return value
        }
        guard cost.amountTZS > 0, let description = clean(cost.description) else { throw FarmError.invalidFarmCost }
        var value = cost
        value.description = description
        value.supplier = clean(cost.supplier)
        value.notes = clean(cost.notes)
        costRecords = costs + [value]
    }

    func financialReport(farmID: UUID, start: Date, end: Date, calendar: Calendar = .current) throws -> FarmFinancialReport {
        guard farm(id: farmID) != nil else { throw FarmError.missingFarm }
        let first = calendar.startOfDay(for: start)
        let last = calendar.startOfDay(for: end)
        guard first <= last, let upper = calendar.date(byAdding: .day, value: 1, to: last) else { throw FarmError.invalidReportPeriod }
        func includes(_ date: Date) -> Bool { date >= first && date < upper }
        var entries = costs.filter { $0.farmID == farmID && includes($0.date) }.map { cost in
            FarmFinancialEntry(id: cost.id, date: cost.date, kind: cost.kind == .purchase ? .purchase : .expense, description: cost.description, amountTZS: cost.amountTZS)
        }
        for pig in animals(in: farmID) {
            guard let disposition = pig.disposition, includes(disposition.date),
                  case let .sale(amount, _, _, _, _) = disposition.details else { continue }
            entries.append(FarmFinancialEntry(id: pig.id, date: disposition.date, kind: .sale, description: "Animal " + pig.tag, amountTZS: amount))
        }
        entries.sort {
            if $0.date != $1.date { return $0.date > $1.date }
            if $0.kind != $1.kind { return $0.kind.rawValue < $1.kind.rawValue }
            return $0.id.uuidString < $1.id.uuidString
        }
        return FarmFinancialReport(farmID: farmID, start: first, end: last, entries: entries)
    }
    init(pigs: [Pig] = []) { self.pigs = pigs }
    var farms: [Farm] { farmRecords ?? [Farm.demo] }

    func farm(id: UUID) -> Farm? { farms.first { $0.id == id } }
    func animals(in farmID: UUID) -> [Pig] { records().filter { $0.assignedFarmID == farmID } }
    func animals(in farmID: UUID, roomID: UUID?) -> [Pig] {
        animals(in: farmID).filter { $0.status == .active && $0.roomID == roomID }
    }
    func statistics(for farmID: UUID) -> FarmStatistics {
        let animals = animals(in: farmID)
        let active = animals.filter { $0.status == .active }
        let sales = animals.reduce(Decimal.zero) { total, pig in
            guard case let .sale(amount, _, _, _, _)? = pig.disposition?.details else { return total }
            return total + Decimal(amount)
        }
        return FarmStatistics(
            animals: animals.count, active: active.count,
            sold: animals.filter { $0.status == .sold }.count,
            deceased: animals.filter { $0.status == .deceased }.count, totalSalesTZS: sales,
            female: active.filter { $0.sex == .female }.count,
            male: active.filter { $0.sex == .male }.count,
            assignedToRoom: active.filter { $0.roomID != nil }.count,
            vaccinationRecords: animals.reduce(0) { $0 + $1.vaccinations.count },
            medicationRecords: animals.reduce(0) { $0 + $1.medications.count },
            dewormingRecords: animals.reduce(0) { $0 + $1.dewormings.count },
            healthChecks: animals.reduce(0) { $0 + $1.healthChecks.count },
            reproductionRecords: animals.reduce(0) { $0 + $1.reproduction.count })
    }

    private func validatedFarm(_ farm: Farm) throws -> Farm {
        var value = farm
        func clean(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
        value.name = clean(value.name); value.type = clean(value.type)
        value.country = clean(value.country); value.region = clean(value.region); value.location = clean(value.location)
        guard !value.name.isEmpty, !value.type.isEmpty, !value.country.isEmpty, !value.region.isEmpty, !value.location.isEmpty, value.employees >= 0 else { throw FarmError.invalidFarm }
        let name = value.managerName.map(clean)
        let phone = value.managerPhone.map(clean)
        value.managerName = name == "" ? nil : name
        value.managerPhone = phone == "" ? nil : phone
        guard !farms.contains(where: { $0.id != value.id && $0.name.caseInsensitiveCompare(value.name) == .orderedSame }) else { throw FarmError.duplicateFarm }
        return value
    }
    mutating func addFarm(_ farm: Farm) throws {
        guard self.farm(id: farm.id) == nil else { throw FarmError.duplicateFarm }
        var value = try validatedFarm(farm)
        value.rooms = []
        farmRecords = farms + [value]
    }
    mutating func updateFarm(_ farm: Farm) throws {
        var values = farms
        guard let index = values.firstIndex(where: { $0.id == farm.id }) else { throw FarmError.missingFarm }
        var value = try validatedFarm(farm)
        value.rooms = values[index].rooms
        values[index] = value
        farmRecords = values
    }
    mutating func addRoom(farmID: UUID, name: String) throws {
        var values = farms
        guard let index = values.firstIndex(where: { $0.id == farmID }) else { throw FarmError.missingFarm }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw FarmError.invalidRoom }
        guard !values[index].rooms.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) else { throw FarmError.duplicateRoom }
        values[index].rooms.append(FarmRoom(name: name))
        farmRecords = values
    }
    private func validateDestination(farmID: UUID, roomID: UUID?) throws {
        guard let farm = farm(id: farmID) else { throw FarmError.missingFarm }
        if let roomID, !farm.rooms.contains(where: { $0.id == roomID }) { throw FarmError.missingRoom }
    }
    mutating func moveAnimal(pigID: UUID, toFarmID: UUID, toRoomID: UUID?, date: Date, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        try validateDestination(farmID: toFarmID, roomID: toRoomID)
        let pig = pigs[index]
        guard date <= now else { throw FarmError.futureDate }
        let day = Calendar.current.startOfDay(for: date)
        let earliest = Calendar.current.startOfDay(for: pig.movements.last?.date ?? pig.birthDate)
        guard day >= earliest, pig.assignedFarmID != toFarmID || pig.roomID != toRoomID else { throw FarmError.invalidMovement }
        let movement = AnimalMovement(date: day, fromFarmID: pig.assignedFarmID, fromRoomID: pig.roomID, toFarmID: toFarmID, toRoomID: toRoomID)
        pigs[index].farmID = toFarmID
        pigs[index].roomID = toRoomID
        pigs[index].movementRecords = pig.movements + [movement]
    }
    var vaccinatedCount: Int { pigs.filter { !$0.vaccinations.isEmpty }.count }
    func records(matching query: String = "", filter: RecordFilter = .all, farmID: UUID? = nil, status: AnimalStatus? = nil) -> [Pig] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return pigs.filter { pig in
            (term.isEmpty || [pig.tag, pig.breed, pig.source ?? ""].contains { $0.localizedCaseInsensitiveContains(term) }) && filter.includes(pig) && (farmID == nil || pig.assignedFarmID == farmID) && (status == nil || pig.status == status)
        }.sorted { $0.tag.localizedStandardCompare($1.tag) == .orderedAscending }
    }
    mutating func add(_ pig: Pig, now: Date = .now) throws {
        var value = pig
        value.tag = pig.tag.trimmingCharacters(in: .whitespacesAndNewlines)
        value.breed = pig.breed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.tag.isEmpty, !value.breed.isEmpty, value.weight.isFinite, value.weight > 0 else { throw FarmError.invalidFields }
        guard value.birthDate <= now else { throw FarmError.futureDate }
        guard !pigs.contains(where: { $0.tag.caseInsensitiveCompare(value.tag) == .orderedSame }) else { throw FarmError.duplicateTag }
        func cleaned(_ text: String?) -> String? {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            return text
        }
        value.source = cleaned(value.source)
        value.sireTag = cleaned(value.sireTag)
        value.damTag = cleaned(value.damTag)
        value.healthNotes = cleaned(value.healthNotes)
        try validateDestination(farmID: value.assignedFarmID, roomID: value.roomID)
        pigs.append(value)
    }
    mutating func updateAnimalProfile(pigID: UUID, update: AnimalProfileUpdate) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        func clean(_ text: String?) -> String? {
            guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            return value
        }
        let pig = pigs[index]
        guard let breed = clean(update.breed) else { throw FarmError.invalidProfile }
        let sire = clean(update.sireTag), dam = clean(update.damTag)
        if let sire, sire.caseInsensitiveCompare(pig.tag) == .orderedSame { throw FarmError.invalidProfile }
        if let dam, dam.caseInsensitiveCompare(pig.tag) == .orderedSame { throw FarmError.invalidProfile }
        if let sire, let dam, sire.caseInsensitiveCompare(dam) == .orderedSame { throw FarmError.invalidProfile }
        pigs[index].breed = breed
        pigs[index].source = clean(update.source)
        pigs[index].sireTag = sire
        pigs[index].damTag = dam
        pigs[index].healthNotes = clean(update.healthNotes)
    }

    mutating func recordWeight(pigID: UUID, record: WeightRecord, now: Date = .now, calendar: Calendar = .current) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        guard record.date <= now else { throw FarmError.futureDate }
        let day = calendar.startOfDay(for: record.date)
        guard record.kilograms.isFinite, record.kilograms > 0,
              day >= calendar.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidWeight }
        guard !pigs[index].weights.contains(where: { calendar.isDate($0.date, inSameDayAs: day) || $0.id == record.id }) else { throw FarmError.duplicateWeightDate }
        var value = record
        value.date = day
        let notes = value.notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        value.notes = notes == "" ? nil : notes
        let history = (pigs[index].weights + [value]).sorted { $0.date < $1.date }
        pigs[index].weightRecords = history
        // Legacy registration weight is retained until the first dated measurement.
        if let latest = history.last { pigs[index].weight = latest.kilograms }
    }

    mutating func vaccinate(pigID: UUID, record: Vaccination, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        var value = record
        value.name = record.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.name.isEmpty else { throw FarmError.invalidVaccination }
        guard value.date <= now else { throw FarmError.futureDate }
        guard value.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidVaccination }
        if let quantity = value.quantityML, !quantity.isFinite || quantity <= 0 { throw FarmError.invalidQuantity }
        if let days = value.withdrawalDays, days < 0 { throw FarmError.invalidWithdrawal }
        if let cost = value.costTZS, !cost.isFinite || cost < 0 { throw FarmError.invalidCost }
        func cleaned(_ text: String?) -> String? {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            return text
        }
        value.reason = cleaned(value.reason)
        value.vetName = cleaned(value.vetName)
        value.vetPhone = cleaned(value.vetPhone)
        pigs[index].vaccinations.append(value)
    }
    mutating func medicate(pigID: UUID, record: Medication, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        var value = record
        value.drug = record.drug.trimmingCharacters(in: .whitespacesAndNewlines)
        value.disease = record.disease.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.drug.isEmpty, !value.disease.isEmpty else { throw FarmError.invalidMedication }
        guard value.date <= now else { throw FarmError.futureDate }
        guard value.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidMedication }
        if let days = value.durationDays, days <= 0 { throw FarmError.invalidDuration }
        if let quantity = value.quantityML, !quantity.isFinite || quantity <= 0 { throw FarmError.invalidQuantity }
        if let days = value.withdrawalDays, days < 0 { throw FarmError.invalidWithdrawal }
        func cleaned(_ text: String?) -> String? {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            return text
        }
        value.vetName = cleaned(value.vetName)
        value.vetPhone = cleaned(value.vetPhone)
        pigs[index].medicationRecords = pigs[index].medications + [value]
    }
    mutating func deworm(pigID: UUID, record: Deworming, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        var value = record
        value.drug = record.drug.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.drug.isEmpty else { throw FarmError.invalidDeworming }
        guard value.date <= now else { throw FarmError.futureDate }
        guard value.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidDeworming }
        pigs[index].dewormingRecords = pigs[index].dewormings + [value]
    }
    mutating func recordHealthCheck(pigID: UUID, record: HealthCheck, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        var value = record
        value.symptoms = record.symptoms.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.symptoms.isEmpty else { throw FarmError.invalidHealthCheck }
        guard value.date <= now else { throw FarmError.futureDate }
        guard value.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidHealthCheck }
        if let temp = value.temperatureC, !temp.isFinite || temp <= 0 { throw FarmError.invalidTemperature }
        let comment = value.comment?.trimmingCharacters(in: .whitespacesAndNewlines)
        value.comment = comment == "" ? nil : comment
        pigs[index].healthCheckRecords = pigs[index].healthChecks + [value]
    }
    var healthActivity: [HealthActivity] {
        var events: [HealthActivity] = []
        for pig in pigs {
            events += pig.vaccinations.map { HealthActivity(id: $0.id, pigID: pig.id, tag: pig.tag, date: $0.date, kind: .vaccination, summary: $0.name) }
            events += pig.medications.map { HealthActivity(id: $0.id, pigID: pig.id, tag: pig.tag, date: $0.date, kind: .medication, summary: $0.drug) }
            events += pig.dewormings.map { HealthActivity(id: $0.id, pigID: pig.id, tag: pig.tag, date: $0.date, kind: .deworming, summary: $0.drug) }
            events += pig.healthChecks.map { HealthActivity(id: $0.id, pigID: pig.id, tag: pig.tag, date: $0.date, kind: .check, summary: $0.symptoms) }
        }
        return events.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }
    mutating func recordReproduction(pigID: UUID, record: ReproductionRecord, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        guard pigs[index].sex == .female else { throw FarmError.reproductionRequiresFemale }
        guard record.date <= now else { throw FarmError.futureDate }
        guard record.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidReproduction }
        var value = record
        value.details = try record.details.validated()
        pigs[index].reproductionRecords = pigs[index].reproduction + [value]
    }
    mutating func recordDisposition(pigID: UUID, disposition: AnimalDisposition, now: Date = .now, calendar: Calendar = .current) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        guard pigs[index].status == .active else { throw FarmError.inactiveAnimal }
        guard disposition.date <= now else { throw FarmError.futureDate }
        let day = calendar.startOfDay(for: disposition.date)
        guard day >= calendar.startOfDay(for: pigs[index].latestRecordDate) else { throw FarmError.invalidDisposition }
        let details = try disposition.details.validated()
        pigs[index].disposition = AnimalDisposition(date: day, details: details)
    }

    func animal(forQR payload: String) -> Pig? {
        guard let id = AnimalQR.animalID(from: payload) else { return nil }
        return pigs.first { $0.id == id }
    }
    static var sample: Herd {
        let now = Date()
        func ago(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now }
        return Herd(pigs: [
            Pig(tag: "PG-001", breed: "Large White", sex: .female, birthDate: ago(270), weight: 86, vaccinations: [Vaccination(name: "Sample vaccination", date: ago(12), notes: "Demonstration record")]),
            Pig(tag: "PG-002", breed: "Landrace", sex: .male, birthDate: ago(180), weight: 62),
            Pig(tag: "PG-003", breed: "Duroc", sex: .female, birthDate: ago(125), weight: 42),
            Pig(tag: "PG-004", breed: "Large White", sex: .female, birthDate: ago(90), weight: 28)
        ])
    }
}

enum RecordFilter: String, CaseIterable, Sendable {
    case all = "All", withRecord = "With record", withoutRecord = "No record"
    func includes(_ pig: Pig) -> Bool {
        switch self {
        case .all: true
        case .withRecord: !pig.vaccinations.isEmpty
        case .withoutRecord: pig.vaccinations.isEmpty
        }
    }
}
