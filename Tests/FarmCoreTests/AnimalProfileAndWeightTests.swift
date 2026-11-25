import XCTest
@testable import FarmCore

final class AnimalProfileAndWeightTests: XCTestCase {
    private let birth = Date(timeIntervalSince1970: 1_735_689_600)
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func makeHerd() -> Herd {
        Herd(pigs: [Pig(tag: "PG-01", breed: "Duroc", sex: .female, birthDate: birth, weight: 20)])
    }

    func testProfileUpdatePreservesIdentityLocationAndHistory() throws {
        var herd = Herd.sample
        let original = herd.pigs[0]
        let farm = Farm(name: "Second farm", type: "Pig farming", country: "Tanzania", region: "Demo", location: "Demo", employees: 0)
        try herd.addFarm(farm)
        try herd.moveAnimal(pigID: original.id, toFarmID: farm.id, toRoomID: nil, date: .now)
        let before = herd.pigs[0]
        try herd.updateAnimalProfile(pigID: before.id, update: AnimalProfileUpdate(breed: " New breed ", source: " Demo source ", sireTag: "S-01", damTag: " ", healthNotes: " Note "))
        let after = herd.pigs[0]
        XCTAssertEqual(after.id, before.id)
        XCTAssertEqual(after.tag, before.tag)
        XCTAssertEqual(after.sex, before.sex)
        XCTAssertEqual(after.birthDate, before.birthDate)
        XCTAssertEqual(after.weight, before.weight)
        XCTAssertEqual(after.farmID, before.farmID)
        XCTAssertEqual(after.movements, before.movements)
        XCTAssertEqual(after.vaccinations, before.vaccinations)
        XCTAssertEqual(after.breed, "New breed")
        XCTAssertEqual(after.source, "Demo source")
        XCTAssertEqual(after.sireTag, "S-01")
        XCTAssertNil(after.damTag)
        XCTAssertEqual(after.healthNotes, "Note")
        XCTAssertEqual(herd.records(matching: "new breed", farmID: farm.id).map(\.id), [after.id])
    }

    func testInvalidProfileUpdatesDoNotMutateHerd() {
        var herd = makeHerd()
        let original = herd
        let id = herd.pigs[0].id
        let invalid = [
            AnimalProfileUpdate(breed: " ", source: nil, sireTag: nil, damTag: nil, healthNotes: nil),
            AnimalProfileUpdate(breed: "Duroc", source: nil, sireTag: " pg-01 ", damTag: nil, healthNotes: nil),
            AnimalProfileUpdate(breed: "Duroc", source: nil, sireTag: "P-01", damTag: "p-01", healthNotes: nil)
        ]
        for update in invalid {
            XCTAssertThrowsError(try herd.updateAnimalProfile(pigID: id, update: update)) {
                XCTAssertEqual($0 as? FarmError, .invalidProfile)
            }
        }
        XCTAssertThrowsError(try herd.updateAnimalProfile(pigID: UUID(), update: AnimalProfileUpdate(breed: "Duroc", source: nil, sireTag: nil, damTag: nil, healthNotes: nil))) {
            XCTAssertEqual($0 as? FarmError, .missingPig)
        }
        XCTAssertEqual(herd, original)
    }

    func testBackfilledWeightDoesNotReplaceLatestMeasurement() throws {
        var herd = makeHerd()
        let id = herd.pigs[0].id
        let earlier = birth.addingTimeInterval(86_400)
        let later = birth.addingTimeInterval(3 * 86_400)
        let now = later.addingTimeInterval(86_400)
        try herd.recordWeight(pigID: id, record: WeightRecord(date: later, kilograms: 25, notes: " Later "), now: now, calendar: calendar)
        try herd.recordWeight(pigID: id, record: WeightRecord(date: earlier, kilograms: 22, notes: " "), now: now, calendar: calendar)
        let pig = herd.pigs[0]
        XCTAssertEqual(pig.weight, 25)
        XCTAssertEqual(pig.weights.map(\.kilograms), [22, 25])
        XCTAssertEqual(pig.weights.map(\.date), [earlier, later])
        XCTAssertNil(pig.weights[0].notes)
        XCTAssertEqual(pig.weights[1].notes, "Later")
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testInvalidWeightAndDuplicateDayAreAtomic() throws {
        var herd = makeHerd()
        let id = herd.pigs[0].id
        let date = birth.addingTimeInterval(86_400)
        let now = date.addingTimeInterval(86_400)
        let record = WeightRecord(date: date, kilograms: 24)
        try herd.recordWeight(pigID: id, record: record, now: now, calendar: calendar)
        let original = herd
        let invalid: [(WeightRecord, FarmError)] = [
            (WeightRecord(date: date.addingTimeInterval(3600), kilograms: 23), .duplicateWeightDate),
            (WeightRecord(date: now, kilograms: 0), .invalidWeight),
            (WeightRecord(date: now, kilograms: .infinity), .invalidWeight),
            (WeightRecord(date: now, kilograms: .nan), .invalidWeight),
            (WeightRecord(date: birth.addingTimeInterval(-86_400), kilograms: 24), .invalidWeight),
            (WeightRecord(date: now.addingTimeInterval(60), kilograms: 24), .futureDate),
            (WeightRecord(id: record.id, date: now, kilograms: 24), .duplicateWeightDate)
        ]
        for (entry, expected) in invalid {
            XCTAssertThrowsError(try herd.recordWeight(pigID: id, record: entry, now: now, calendar: calendar)) {
                XCTAssertEqual($0 as? FarmError, expected)
            }
            XCTAssertEqual(herd, original)
        }
    }

    func testLegacyPigRetainsRegistrationWeight() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","tag":"A","breed":"Duroc","sex":"Female","birthDate":0,"weight":12,"vaccinations":[]}"#
        let pig = try JSONDecoder().decode(Pig.self, from: Data(json.utf8))
        XCTAssertEqual(pig.weight, 12)
        XCTAssertTrue(pig.weights.isEmpty)
    }

    func testFarmFilterCombinesSearchAndVaccinationFilter() throws {
        var herd = Herd.sample
        let farm = Farm(name: "Second farm", type: "Pig farming", country: "Tanzania", region: "Demo", location: "Demo", employees: 0)
        try herd.addFarm(farm)
        let pig = herd.pigs[0]
        try herd.moveAnimal(pigID: pig.id, toFarmID: farm.id, toRoomID: nil, date: .now)
        XCTAssertEqual(herd.records(matching: pig.tag, filter: .withRecord, farmID: farm.id).map(\.id), [pig.id])
        XCTAssertTrue(herd.records(matching: pig.tag, filter: .withRecord, farmID: Farm.demo.id).isEmpty)
        XCTAssertTrue(herd.records(matching: pig.tag, filter: .withoutRecord, farmID: farm.id).isEmpty)
        XCTAssertEqual(herd.records(farmID: farm.id).count, 1)
    }
}
