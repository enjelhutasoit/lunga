import XCTest
@testable import FarmCore

final class AnimalIdentityValidationTests: XCTestCase {
    func testNormalizedTagTrimsWhitespaceAndConvertsEmptyToNil() {
        XCTAssertEqual(AnimalIdentityValidation.normalizedTag(" PG-01 "), "PG-01")
        XCTAssertNil(AnimalIdentityValidation.normalizedTag(" \n "))
        XCTAssertNil(AnimalIdentityValidation.normalizedTag(nil))
    }

    func testParentsMayBeUnspecifiedOrDistinct() {
        XCTAssertTrue(AnimalIdentityValidation.validParentTags(animalTag: "PG-01", sireTag: nil, damTag: " "))
        XCTAssertTrue(AnimalIdentityValidation.validParentTags(animalTag: " PG-01 ", sireTag: " S-01 ", damTag: " D-01 "))
    }

    func testRejectsSelfReferenceIgnoringCaseAndWhitespace() {
        XCTAssertFalse(AnimalIdentityValidation.validParentTags(animalTag: "PG-01", sireTag: " pg-01 ", damTag: nil))
        XCTAssertFalse(AnimalIdentityValidation.validParentTags(animalTag: " PG-01 ", sireTag: nil, damTag: "pg-01"))
    }

    func testRejectsIdenticalParentsAndEmptyAnimalTag() {
        XCTAssertFalse(AnimalIdentityValidation.validParentTags(animalTag: "PG-01", sireTag: " P-01 ", damTag: "p-01"))
        XCTAssertFalse(AnimalIdentityValidation.validParentTags(animalTag: " ", sireTag: nil, damTag: nil))
    }
}
