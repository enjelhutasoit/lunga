import XCTest
@testable import FarmCore

final class AnimalIdentityIntegrationTests: XCTestCase {
    func testDuplicateAnimalIDCannotReplaceExistingRecord() throws {
        var herd = Herd.sample
        let original = herd
        var duplicate = try XCTUnwrap(herd.pigs.first)
        duplicate.tag = "UNIQUE-TAG"
        XCTAssertThrowsError(try herd.add(duplicate)) {
            XCTAssertEqual($0 as? FarmError, .duplicateAnimalID)
        }
        XCTAssertEqual(herd, original)
    }

    func testRegistrationAndEditingRejectTheSameInvalidParents() throws {
        var herd = Herd.sample
        let original = herd
        let date = Date.now
        let tag = "NEW"
        for (sire, dam) in [(" new ", "P-02"), ("P-01", " p-01 "), ("P-01", "NEW")] {
            let candidate = Pig(tag: tag, breed: "Duroc", sex: .female, birthDate: date, weight: 12, sireTag: sire, damTag: dam)
            XCTAssertThrowsError(try herd.add(candidate, now: date)) {
                XCTAssertEqual($0 as? FarmError, .invalidProfile)
            }
        }
        XCTAssertEqual(herd, original)
        let existing = try XCTUnwrap(herd.pigs.first)
        let update = AnimalProfileUpdate(breed: existing.breed, source: nil, sireTag: existing.tag.lowercased(), damTag: nil, healthNotes: nil)
        XCTAssertThrowsError(try herd.updateAnimalProfile(pigID: existing.id, update: update)) {
            XCTAssertEqual($0 as? FarmError, .invalidProfile)
        }
        XCTAssertEqual(herd, original)
    }

    func testValidRegistrationAndQRIdentitySurvivePersistence() throws {
        var herd = Herd.sample
        let date = Date.now
        let pig = Pig(tag: " NEW ", breed: "Duroc", sex: .female, birthDate: date, weight: 12, sireTag: " S-01 ", damTag: " D-01 ")
        try herd.add(pig, now: date)
        let decoded = try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd))
        let saved = try XCTUnwrap(decoded.animal(forQR: AnimalQR.payload(for: pig.id)))
        XCTAssertEqual(saved.id, pig.id)
        XCTAssertEqual(saved.tag, "NEW")
        XCTAssertEqual(saved.sireTag, "S-01")
        XCTAssertEqual(saved.damTag, "D-01")
    }
}
