import XCTest
@testable import FarmCore
final class HerdTests: XCTestCase {
    func testRegistrationTrimsAndRejectsDuplicate() throws {
        var herd = Herd()
        let pig = Pig(tag: " PG-001 ", breed: " Duroc ", sex: .female, birthDate: .now, weight: 45)
        try herd.add(pig)
        XCTAssertEqual(herd.pigs.first?.tag, "PG-001")
        XCTAssertThrowsError(try herd.add(pig)) { XCTAssertEqual($0 as? FarmError, .duplicateTag) }
    }
    func testRejectsInvalidWeight() {
        var herd = Herd()
        XCTAssertThrowsError(try herd.add(Pig(tag: "A", breed: "Duroc", sex: .male, birthDate: .now, weight: .infinity)))
        XCTAssertTrue(herd.pigs.isEmpty)
    }
    func testVaccinationUpdatesCountAndSurvivesEncoding() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let initial = herd.vaccinatedCount
        try herd.vaccinate(pigID: id, record: Vaccination(name: " Example ", date: .now, notes: "Demo"))
        XCTAssertEqual(herd.vaccinatedCount, initial + 1)
        XCTAssertEqual(herd.pigs[1].vaccinations.first?.name, "Example")
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }
    func testMissingAnimalAndFutureDate() {
        var herd = Herd.sample
        XCTAssertThrowsError(try herd.vaccinate(pigID: UUID(), record: Vaccination(name: "Sample", date: .now, notes: ""))) { XCTAssertEqual($0 as? FarmError, .missingPig) }
        XCTAssertThrowsError(try herd.vaccinate(pigID: herd.pigs[0].id, record: Vaccination(name: "Sample", date: .now.addingTimeInterval(3600), notes: ""))) { XCTAssertEqual($0 as? FarmError, .futureDate) }
    }
}

extension HerdTests {
    func testOptionalRegistrationMetadataRoundTrip() throws {
        var herd = Herd()
        try herd.add(Pig(tag: "A", breed: "Duroc", sex: .male, birthDate: .now, weight: 12, source: " Local farm ", sireTag: " ", damTag: "D-01", healthNotes: " Observed "))
        let pig = try XCTUnwrap(herd.pigs.first)
        XCTAssertEqual(pig.source, "Local farm")
        XCTAssertNil(pig.sireTag)
        XCTAssertEqual(pig.damTag, "D-01")
        XCTAssertEqual(pig.healthNotes, "Observed")
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }
    func testLegacyRecordDecodesWithoutMetadata() throws {
        let data = try JSONEncoder().encode(Herd.sample)
        let decoded = try JSONDecoder().decode(Herd.self, from: data)
        XCTAssertNil(decoded.pigs[0].source)
        XCTAssertNil(decoded.pigs[0].damTag)
    }
    func testSearchAndVaccinationFilters() throws {
        var herd = Herd.sample
        XCTAssertEqual(herd.records(matching: "  duroc ").map(\.tag), ["PG-003"])
        XCTAssertEqual(herd.records(filter: .withRecord).count, 1)
        XCTAssertEqual(herd.records(filter: .withoutRecord).count, 3)
        try herd.add(Pig(tag: "PG-000", breed: "Duroc", sex: .male, birthDate: .now, weight: 10, source: "Local farm"))
        XCTAssertEqual(herd.records(matching: "local", filter: .withoutRecord).map(\.tag), ["PG-000"])
        XCTAssertEqual(herd.records().first?.tag, "PG-000")
    }
}

extension HerdTests {
    func testVaccinationDetailsRoundTrip() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let record = Vaccination(name: "Example", date: .now, notes: "Demo", expiryDate: .now, quantityML: 2.5, withdrawalDays: 0, reason: " Routine ", vetName: " Vet ", vetPhone: " +255 000 ", costTZS: 1500)
        try herd.vaccinate(pigID: id, record: record)
        let saved = try XCTUnwrap(herd.pigs[1].vaccinations.first)
        XCTAssertEqual(saved.reason, "Routine")
        XCTAssertEqual(saved.vetName, "Vet")
        XCTAssertEqual(saved.vetPhone, "+255 000")
        XCTAssertEqual(saved.quantityML, 2.5)
        XCTAssertEqual(saved.withdrawalDays, 0)
        XCTAssertEqual(saved.costTZS, 1500)
        XCTAssertEqual(saved.expiryDate, record.expiryDate)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }
    func testLegacyVaccinationDecoding() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","name":"Example","date":0,"notes":"Demo"}"#
        let record = try JSONDecoder().decode(Vaccination.self, from: Data(json.utf8))
        XCTAssertEqual(record.name, "Example")
        XCTAssertNil(record.expiryDate)
        XCTAssertNil(record.quantityML)
        XCTAssertNil(record.withdrawalDays)
        XCTAssertNil(record.costTZS)
        XCTAssertNil(record.reason)
        XCTAssertNil(record.vetName)
        XCTAssertNil(record.vetPhone)
    }
    func testInvalidVaccinationNumbersDoNotMutateHerd() {
        var herd = Herd.sample
        let original = herd
        let id = herd.pigs[1].id
        var record = Vaccination(name: "Example", date: .now, notes: "")
        record.quantityML = .infinity
        XCTAssertThrowsError(try herd.vaccinate(pigID: id, record: record)) { XCTAssertEqual($0 as? FarmError, .invalidQuantity) }
        record.quantityML = nil
        record.withdrawalDays = -1
        XCTAssertThrowsError(try herd.vaccinate(pigID: id, record: record)) { XCTAssertEqual($0 as? FarmError, .invalidWithdrawal) }
        record.withdrawalDays = nil
        record.costTZS = -1
        XCTAssertThrowsError(try herd.vaccinate(pigID: id, record: record)) { XCTAssertEqual($0 as? FarmError, .invalidCost) }
        XCTAssertEqual(herd, original)
    }
}
