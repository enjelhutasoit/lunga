import Foundation

enum Sex: String, Codable, CaseIterable, Sendable { case female = "Female", male = "Male" }
struct Vaccination: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var date: Date
    var notes: String
}
struct Pig: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var tag: String
    var breed: String
    var sex: Sex
    var birthDate: Date
    var weight: Double
    var vaccinations: [Vaccination] = []
}
enum FarmError: LocalizedError, Equatable {
    case invalidFields, duplicateTag, missingPig, futureDate
    var errorDescription: String? {
        switch self {
        case .invalidFields: "Enter a tag, breed and valid positive weight."
        case .duplicateTag: "An animal with this tag already exists."
        case .missingPig: "This animal no longer exists."
        case .futureDate: "The date cannot be in the future."
        }
    }
}
struct Herd: Codable, Equatable, Sendable {
    private(set) var pigs: [Pig]
    init(pigs: [Pig] = []) { self.pigs = pigs }
    var vaccinatedCount: Int { pigs.filter { !$0.vaccinations.isEmpty }.count }
    mutating func add(_ pig: Pig, now: Date = .now) throws {
        var value = pig
        value.tag = pig.tag.trimmingCharacters(in: .whitespacesAndNewlines)
        value.breed = pig.breed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.tag.isEmpty, !value.breed.isEmpty, value.weight.isFinite, value.weight > 0 else { throw FarmError.invalidFields }
        guard value.birthDate <= now else { throw FarmError.futureDate }
        guard !pigs.contains(where: { $0.tag.caseInsensitiveCompare(value.tag) == .orderedSame }) else { throw FarmError.duplicateTag }
        pigs.append(value)
    }
    mutating func vaccinate(pigID: UUID, record: Vaccination, now: Date = .now) throws {
        guard let index = pigs.firstIndex(where: { $0.id == pigID }) else { throw FarmError.missingPig }
        var value = record
        value.name = record.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.name.isEmpty else { throw FarmError.invalidFields }
        guard value.date <= now else { throw FarmError.futureDate }
        guard value.date >= Calendar.current.startOfDay(for: pigs[index].birthDate) else { throw FarmError.invalidFields }
        pigs[index].vaccinations.append(value)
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
