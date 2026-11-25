import Foundation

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
