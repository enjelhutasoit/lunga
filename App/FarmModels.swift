import Foundation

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
