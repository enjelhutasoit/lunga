import XCTest
@testable import FarmCore

final class AnimalDispositionTests: XCTestCase {
    func testSalePreservesHistoryAndUpdatesInventory() throws {
        var herd = Herd.sample
        let pig = herd.pigs[0]
        try herd.addRoom(farmID: Farm.demo.id, name: "Demo room")
        let room = try XCTUnwrap(herd.farm(id: Farm.demo.id)?.rooms.first)
        let date = Date.now
        try herd.moveAnimal(pigID: pig.id, toFarmID: Farm.demo.id, toRoomID: room.id, date: date, now: date)
        let sale = AnimalDisposition(date: date, details: .sale(amountTZS: 450_000, reason: " Demo sale ", details: " Sample ", buyerName: " Buyer ", buyerPhone: " "))
        try herd.recordDisposition(pigID: pig.id, disposition: sale, now: date)
        let saved = try XCTUnwrap(herd.pigs.first { $0.id == pig.id })
        XCTAssertEqual(saved.status, .sold)
        XCTAssertEqual(saved.vaccinations, pig.vaccinations)
        XCTAssertEqual(saved.roomID, room.id)
        XCTAssertEqual(saved.disposition?.details, .sale(amountTZS: 450_000, reason: "Demo sale", details: "Sample", buyerName: "Buyer", buyerPhone: nil))
        XCTAssertTrue(herd.animals(in: Farm.demo.id, roomID: room.id).isEmpty)
        let stats = herd.statistics(for: Farm.demo.id)
        XCTAssertEqual(stats.animals, 4)
        XCTAssertEqual(stats.active, 3)
        XCTAssertEqual(stats.sold, 1)
        XCTAssertEqual(stats.deceased, 0)
        XCTAssertEqual(stats.assignedToRoom, 0)
        XCTAssertEqual(stats.totalSalesTZS, Decimal(450_000))
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testDeathAndSaleAreMutuallyExclusiveAndInactiveRecordsAreReadOnly() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let date = Date.now
        try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: date, details: .death(type: " Example ", disease: " ", reason: " Recorded observation ")), now: date)
        let original = herd
        let pig = herd.pigs[1]
        XCTAssertEqual(pig.status, .deceased)
        XCTAssertEqual(pig.disposition?.details, .death(type: "Example", disease: nil, reason: "Recorded observation"))
        XCTAssertThrowsError(try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: date, details: .sale(amountTZS: 1, reason: "Demo", details: nil, buyerName: nil, buyerPhone: nil)), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.recordWeight(pigID: id, record: WeightRecord(date: date, kilograms: 20), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.vaccinate(pigID: id, record: Vaccination(name: "Demo", date: date, notes: ""), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.medicate(pigID: id, record: Medication(drug: "Demo", disease: "Example", date: date), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.deworm(pigID: id, record: Deworming(date: date, drug: "Demo"), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.recordHealthCheck(pigID: id, record: HealthCheck(date: date, symptoms: "Demo"), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.recordReproduction(pigID: id, record: ReproductionRecord(date: date, details: .heatDetection(onHeat: false)), now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.updateAnimalProfile(pigID: id, update: AnimalProfileUpdate(breed: "Demo", source: nil, sireTag: nil, damTag: nil, healthNotes: nil))) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertThrowsError(try herd.moveAnimal(pigID: id, toFarmID: Farm.demo.id, toRoomID: nil, date: date, now: date)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertEqual(herd, original)
        XCTAssertEqual(herd.statistics(for: Farm.demo.id).deceased, 1)
    }

    func testInvalidDispositionLeavesHerdUnchanged() {
        var herd = Herd.sample
        let original = herd
        let pig = herd.pigs[0]
        let now = Date.now
        let invalid: [(AnimalDisposition, FarmError)] = [
            (AnimalDisposition(date: now, details: .sale(amountTZS: -1, reason: "Demo", details: nil, buyerName: nil, buyerPhone: nil)), .invalidDisposition),
            (AnimalDisposition(date: now, details: .death(type: " ", disease: nil, reason: "Demo")), .invalidDisposition),
            (AnimalDisposition(date: now, details: .death(type: "Example", disease: nil, reason: " ")), .invalidDisposition),
            (AnimalDisposition(date: pig.birthDate.addingTimeInterval(-86_400 * 2), details: .death(type: "Demo", disease: nil, reason: "Demo")), .invalidDisposition),
            (AnimalDisposition(date: now.addingTimeInterval(3600), details: .death(type: "Demo", disease: nil, reason: "Demo")), .futureDate)
        ]
        for (record, expected) in invalid {
            XCTAssertThrowsError(try herd.recordDisposition(pigID: pig.id, disposition: record, now: now)) { XCTAssertEqual($0 as? FarmError, expected) }
            XCTAssertEqual(herd, original)
        }
    }

    func testDispositionCannotPredateWeightMeasurement() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        let now = Date.now
        try herd.recordWeight(pigID: id, record: WeightRecord(date: now, kilograms: 50), now: now)
        let original = herd
        let date = now.addingTimeInterval(-172_800)
        XCTAssertThrowsError(try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: date, details: .death(type: "Example", disease: nil, reason: "Example")), now: now)) { XCTAssertEqual($0 as? FarmError, .invalidDisposition) }
        XCTAssertEqual(herd, original)
    }

    func testStatusFiltersAndQRResolveArchivedAnimals() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        let code = AnimalQR.payload(for: id)
        XCTAssertEqual(AnimalQR.animalID(from: code), id)
        XCTAssertEqual(herd.animal(forQR: " " + code + "\n")?.id, id)
        XCTAssertNil(AnimalQR.animalID(from: id.uuidString))
        XCTAssertNil(AnimalQR.animalID(from: "https://example.com/" + code))
        XCTAssertNil(AnimalQR.animalID(from: "pigfarm:v2:" + id.uuidString))
        XCTAssertNil(AnimalQR.animalID(from: code + "/extra"))
        XCTAssertNil(herd.animal(forQR: AnimalQR.payload(for: UUID())))
        try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: .now, details: .death(type: "Example", disease: nil, reason: "Example")))
        XCTAssertTrue(herd.records(status: .sold).isEmpty)
        XCTAssertEqual(herd.records(farmID: Farm.demo.id, status: .deceased).map(\.id), [id])
        XCTAssertEqual(herd.records(status: .active).count, 3)
        XCTAssertEqual(herd.animal(forQR: code)?.status, .deceased)
    }

    func testLegacyAnimalIsActiveAndSaleTotalsAvoidIntegerOverflow() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","tag":"A","breed":"Duroc","sex":"Female","birthDate":0,"weight":12,"vaccinations":[]}"#
        let legacy = try JSONDecoder().decode(Pig.self, from: Data(json.utf8))
        XCTAssertEqual(legacy.status, .active)
        XCTAssertNil(legacy.disposition)
        var herd = Herd.sample
        for pig in herd.pigs.prefix(2) {
            try herd.recordDisposition(pigID: pig.id, disposition: AnimalDisposition(date: .now, details: .sale(amountTZS: Int64.max, reason: "Test", details: nil, buyerName: nil, buyerPhone: nil)))
        }
        XCTAssertEqual(herd.statistics(for: Farm.demo.id).totalSalesTZS, Decimal(Int64.max) * Decimal(2))
    }
}
