import XCTest
@testable import FarmCore

final class HealthActivityTests: XCTestCase {
    func testDewormingAndHealthCheckRoundTrip() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let date = Date.now
        try herd.deworm(pigID: id, record: Deworming(date: date, drug: " Example "))
        try herd.recordHealthCheck(pigID: id, record: HealthCheck(date: date, symptoms: " Observation ", temperatureC: 38, comment: " Note "))
        let pig = herd.pigs[1]
        XCTAssertEqual(pig.dewormings.first?.drug, "Example")
        XCTAssertEqual(pig.healthChecks.first?.symptoms, "Observation")
        XCTAssertEqual(pig.healthChecks.first?.temperatureC, 38)
        XCTAssertEqual(pig.healthChecks.first?.comment, "Note")
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testLegacyRecordsHaveEmptyHealthHistories() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","tag":"A","breed":"Duroc","sex":"Male","birthDate":0,"weight":12,"vaccinations":[]}"#
        let pig = try JSONDecoder().decode(Pig.self, from: Data(json.utf8))
        XCTAssertTrue(pig.dewormings.isEmpty)
        XCTAssertTrue(pig.healthChecks.isEmpty)
    }

    func testInvalidHealthRecordsDoNotMutateHerd() {
        var herd = Herd.sample
        let original = herd
        let id = herd.pigs[1].id
        let date = Date.now
        XCTAssertThrowsError(try herd.deworm(pigID: id, record: Deworming(date: date, drug: " "))) { XCTAssertEqual($0 as? FarmError, .invalidDeworming) }
        XCTAssertThrowsError(try herd.deworm(pigID: id, record: Deworming(date: date.addingTimeInterval(60), drug: "Demo"), now: date)) { XCTAssertEqual($0 as? FarmError, .futureDate) }
        XCTAssertThrowsError(try herd.recordHealthCheck(pigID: id, record: HealthCheck(date: date, symptoms: " "))) { XCTAssertEqual($0 as? FarmError, .invalidHealthCheck) }
        XCTAssertThrowsError(try herd.recordHealthCheck(pigID: id, record: HealthCheck(date: date, symptoms: "Demo", temperatureC: .infinity))) { XCTAssertEqual($0 as? FarmError, .invalidTemperature) }
        XCTAssertThrowsError(try herd.recordHealthCheck(pigID: UUID(), record: HealthCheck(date: date, symptoms: "Demo"))) { XCTAssertEqual($0 as? FarmError, .missingPig) }
        XCTAssertEqual(herd, original)
    }

    func testUnifiedActivityOrdersAllFourRecordTypes() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let now = Date.now
        try herd.vaccinate(pigID: id, record: Vaccination(name: "V", date: now.addingTimeInterval(-180), notes: ""), now: now)
        try herd.medicate(pigID: id, record: Medication(drug: "M", disease: "Demo", date: now.addingTimeInterval(-120)), now: now)
        try herd.deworm(pigID: id, record: Deworming(date: now.addingTimeInterval(-60), drug: "D"), now: now)
        try herd.recordHealthCheck(pigID: id, record: HealthCheck(date: now, symptoms: "H"), now: now)
        let events = herd.healthActivity.filter { $0.pigID == id }
        XCTAssertEqual(events.map(\.kind), [.check, .deworming, .medication, .vaccination])
        XCTAssertEqual(events.map(\.summary), ["H", "D", "M", "V"])
        XCTAssertTrue(events.allSatisfy { $0.tag == "PG-002" })
        XCTAssertEqual(Set(events.map(\.id)).count, 4)
    }
}
