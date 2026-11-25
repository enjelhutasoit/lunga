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
