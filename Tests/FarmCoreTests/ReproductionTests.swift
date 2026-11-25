import XCTest
@testable import FarmCore

final class ReproductionTests: XCTestCase {
    func testAllFiveTypesRoundTrip() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        let date = Date.now
        let entries: [ReproductionDetails] = [
            .heatDetection(onHeat: true),
            .pregnancyCheck(pregnant: false),
            .insemination(type: " Example ", boarID: " PG-002 ", source: " ", sourcePhone: nil),
            .farrowing(alive: 8, dead: 1, mummified: 0, averageWeightKg: 1.2),
            .weaning(piglets: 7, breed: " Duroc ", crossBreed: " Sample cross ")
        ]
        for entry in entries {
            try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: date, details: entry), now: date)
        }
        let records = herd.pigs[0].reproduction
        XCTAssertEqual(records.map(\.details.kind), ReproductionKind.allCases)
        XCTAssertEqual(records[2].details, .insemination(type: "Example", boarID: "PG-002", source: nil, sourcePhone: nil))
        XCTAssertEqual(records[4].details, .weaning(piglets: 7, breed: "Duroc", crossBreed: "Sample cross"))
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
        XCTAssertTrue(herd.pigs[1].reproduction.isEmpty)
    }

    func testRejectsInvalidLitterWithoutMutation() {
        var herd = Herd.sample
        let original = herd
        let id = herd.pigs[0].id
        let invalid: [ReproductionDetails] = [
            .farrowing(alive: -1, dead: 0, mummified: 0, averageWeightKg: nil),
            .farrowing(alive: 0, dead: 0, mummified: 0, averageWeightKg: nil),
            .farrowing(alive: 1, dead: 0, mummified: 0, averageWeightKg: .infinity),
            .weaning(piglets: 0, breed: "Duroc", crossBreed: nil),
            .weaning(piglets: 1, breed: " ", crossBreed: nil)
        ]
        for entry in invalid {
            XCTAssertThrowsError(try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: .now, details: entry))) {
                XCTAssertEqual($0 as? FarmError, .invalidLitter)
            }
        }
        XCTAssertEqual(herd, original)
    }

    func testRejectsInvalidAnimalDateAndInseminationType() {
        var herd = Herd.sample
        let original = herd
        let date = Date.now
        let record = ReproductionRecord(date: date, details: .heatDetection(onHeat: false))
        XCTAssertThrowsError(try herd.recordReproduction(pigID: herd.pigs[1].id, record: record, now: date)) {
            XCTAssertEqual($0 as? FarmError, .reproductionRequiresFemale)
        }
        XCTAssertThrowsError(try herd.recordReproduction(pigID: UUID(), record: record, now: date)) {
            XCTAssertEqual($0 as? FarmError, .missingPig)
        }
        let id = herd.pigs[0].id
        XCTAssertThrowsError(try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: date.addingTimeInterval(60), details: record.details), now: date)) {
            XCTAssertEqual($0 as? FarmError, .futureDate)
        }
        XCTAssertThrowsError(try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: herd.pigs[0].birthDate.addingTimeInterval(-172800), details: record.details), now: date)) {
            XCTAssertEqual($0 as? FarmError, .invalidReproduction)
        }
        XCTAssertThrowsError(try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: date, details: .insemination(type: " ", boarID: nil, source: nil, sourcePhone: nil)), now: date)) {
            XCTAssertEqual($0 as? FarmError, .invalidReproduction)
        }
        XCTAssertEqual(herd, original)
    }

    func testLegacyPigDecodesWithoutReproductionRecords() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","tag":"A","breed":"Duroc","sex":"Female","birthDate":0,"weight":12,"vaccinations":[]}"#
        let pig = try JSONDecoder().decode(Pig.self, from: Data(json.utf8))
        XCTAssertTrue(pig.reproduction.isEmpty)
    }

    func testAllDeadLitterIsRecordedWithoutInventingPiglets() throws {
        var herd = Herd.sample
        let initialCount = herd.pigs.count
        let id = herd.pigs[0].id
        let entry = ReproductionDetails.farrowing(alive: 0, dead: 2, mummified: 1, averageWeightKg: nil)
        try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: .now, details: entry))
        XCTAssertEqual(herd.pigs[0].reproduction.first?.details, entry)
        XCTAssertEqual(herd.pigs.count, initialCount)
    }
}
