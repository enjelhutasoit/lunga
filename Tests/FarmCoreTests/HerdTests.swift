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
