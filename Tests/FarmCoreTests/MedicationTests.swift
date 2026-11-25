import XCTest
@testable import FarmCore

final class MedicationTests: XCTestCase {
    func testMedicationRecordRoundTrip() throws {
        var herd = Herd.sample
        let pigID = herd.pigs[1].id
        let date = Date.now
        let record = Medication(drug: " Example ", disease: " Sample observation ", date: date, durationDays: 3, expiryDate: date, quantityML: 1.5, withdrawalDays: 0, vetName: " Demo ", vetPhone: " ")
        try herd.medicate(pigID: pigID, record: record)
        let saved = try XCTUnwrap(herd.pigs[1].medications.first)
        XCTAssertEqual(saved.drug, "Example")
        XCTAssertEqual(saved.disease, "Sample observation")
        XCTAssertEqual(saved.durationDays, 3)
        XCTAssertEqual(saved.expiryDate, date)
        XCTAssertEqual(saved.quantityML, 1.5)
        XCTAssertEqual(saved.withdrawalDays, 0)
        XCTAssertEqual(saved.vetName, "Demo")
        XCTAssertNil(saved.vetPhone)
        XCTAssertTrue(herd.pigs[0].medications.isEmpty)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testLegacyPigDecodesWithoutMedicationStorage() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","tag":"A","breed":"Duroc","sex":"Male","birthDate":0,"weight":12,"vaccinations":[]}"#
        let pig = try JSONDecoder().decode(Pig.self, from: Data(json.utf8))
        XCTAssertNil(pig.medicationRecords)
        XCTAssertTrue(pig.medications.isEmpty)
    }

    func testInvalidMedicationDoesNotMutateHerd() {
        var herd = Herd.sample
        let original = herd
        let id = herd.pigs[1].id
        let date = Date.now
        let cases: [(Medication, FarmError)] = [
            (Medication(drug: " ", disease: "Example", date: date), .invalidMedication),
            (Medication(drug: "Example", disease: " ", date: date), .invalidMedication),
            (Medication(drug: "Example", disease: "Example", date: date, durationDays: 0), .invalidDuration),
            (Medication(drug: "Example", disease: "Example", date: date, quantityML: .nan), .invalidQuantity),
            (Medication(drug: "Example", disease: "Example", date: date, withdrawalDays: -1), .invalidWithdrawal),
            (Medication(drug: "Example", disease: "Example", date: date.addingTimeInterval(3600)), .futureDate),
            (Medication(drug: "Example", disease: "Example", date: herd.pigs[1].birthDate.addingTimeInterval(-172800)), .invalidMedication)
        ]
        for (record, expected) in cases {
            XCTAssertThrowsError(try herd.medicate(pigID: id, record: record, now: date)) { XCTAssertEqual($0 as? FarmError, expected) }
            XCTAssertEqual(herd, original)
        }
        XCTAssertThrowsError(try herd.medicate(pigID: UUID(), record: Medication(drug: "Example", disease: "Example", date: date))) { XCTAssertEqual($0 as? FarmError, .missingPig) }
        XCTAssertEqual(herd, original)
    }

    func testMultipleMedicationsDoNotChangeVaccinationRecords() throws {
        var herd = Herd.sample
        let pigID = herd.pigs[0].id
        let vaccinations = herd.pigs[0].vaccinations
        try herd.medicate(pigID: pigID, record: Medication(drug: "Example A", disease: "Demo", date: .now))
        try herd.medicate(pigID: pigID, record: Medication(drug: "Example B", disease: "Demo", date: .now))
        XCTAssertEqual(herd.pigs[0].medications.map(\.drug), ["Example A", "Example B"])
        XCTAssertEqual(herd.pigs[0].vaccinations, vaccinations)
    }
}
