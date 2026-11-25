import XCTest
@testable import FarmCore

final class FarmManagementTests: XCTestCase {
    private func farm(_ name: String = "Test Farm") -> Farm {
        Farm(name: name, type: "Pig farming", country: "Tanzania", region: "Demo", location: "Sample", employees: 2)
    }

    func testLegacyHerdUsesStableDefaultFarm() throws {
        let json = #"{"pigs":[{"id":"00000000-0000-0000-0000-000000000002","tag":"A","breed":"Duroc","sex":"Female","birthDate":0,"weight":12,"vaccinations":[]}]}"#
        let herd = try JSONDecoder().decode(Herd.self, from: Data(json.utf8))
        XCTAssertEqual(herd.farms, [Farm.demo])
        XCTAssertEqual(herd.animals(in: Farm.demo.id).map(\.tag), ["A"])
        XCTAssertNil(herd.pigs.first?.roomID)
    }

    func testFarmAndRoomCreationAndEditing() throws {
        var herd = Herd.sample
        var value = farm(" New farm ")
        try herd.addFarm(value)
        try herd.addRoom(farmID: value.id, name: " Room 1 ")
        value.name = "Updated farm"
        value.managerName = " Demo manager "
        try herd.updateFarm(value)
        let result = try XCTUnwrap(herd.farm(id: value.id))
        XCTAssertEqual(result.name, "Updated farm")
        XCTAssertEqual(result.managerName, "Demo manager")
        XCTAssertEqual(result.rooms.map(\.name), ["Room 1"])
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testInvalidFarmAndRoomChangesAreAtomic() throws {
        var herd = Herd.sample
        try herd.addRoom(farmID: Farm.demo.id, name: "A")
        let original = herd
        XCTAssertThrowsError(try herd.addFarm(farm("greenfield farm"))) { XCTAssertEqual($0 as? FarmError, .duplicateFarm) }
        var invalid = farm()
        invalid.employees = -1
        XCTAssertThrowsError(try herd.addFarm(invalid)) { XCTAssertEqual($0 as? FarmError, .invalidFarm) }
        XCTAssertThrowsError(try herd.addRoom(farmID: Farm.demo.id, name: " a ")) { XCTAssertEqual($0 as? FarmError, .duplicateRoom) }
        XCTAssertThrowsError(try herd.addRoom(farmID: Farm.demo.id, name: " ")) { XCTAssertEqual($0 as? FarmError, .invalidRoom) }
        XCTAssertThrowsError(try herd.addRoom(farmID: UUID(), name: "B")) { XCTAssertEqual($0 as? FarmError, .missingFarm) }
        XCTAssertEqual(herd, original)
    }

    func testRegistrationAndMovementUpdateFarmStatistics() throws {
        var herd = Herd.sample
        let second = farm()
        try herd.addFarm(second)
        try herd.addRoom(farmID: second.id, name: "Nursery")
        let room = try XCTUnwrap(herd.farm(id: second.id)?.rooms.first)
        let id = herd.pigs[0].id
        let date = Date.now
        try herd.moveAnimal(pigID: id, toFarmID: second.id, toRoomID: room.id, date: date, now: date)
        XCTAssertEqual(herd.statistics(for: Farm.demo.id).animals, 3)
        XCTAssertEqual(herd.statistics(for: second.id).animals, 1)
        XCTAssertEqual(herd.statistics(for: second.id).assignedToRoom, 1)
        XCTAssertEqual(herd.statistics(for: second.id).vaccinationRecords, 1)
        let move = try XCTUnwrap(herd.pigs[0].movements.first)
        XCTAssertEqual(move.fromFarmID, Farm.demo.id)
        XCTAssertEqual(move.toRoomID, room.id)
        try herd.add(Pig(tag: "NEW", breed: "Duroc", sex: .male, birthDate: date, weight: 12, farmID: second.id, roomID: room.id), now: date)
        XCTAssertEqual(herd.animals(in: second.id, roomID: room.id).count, 2)
        XCTAssertEqual(herd.statistics(for: second.id).male, 1)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testRejectsWrongRoomNoOpAndOutOfOrderMovement() throws {
        var herd = Herd.sample
        let second = farm()
        try herd.addFarm(second)
        try herd.addRoom(farmID: second.id, name: "Room A")
        let room = try XCTUnwrap(herd.farm(id: second.id)?.rooms.first)
        let id = herd.pigs[0].id
        let date = Date.now
        try herd.moveAnimal(pigID: id, toFarmID: second.id, toRoomID: room.id, date: date, now: date)
        let original = herd
        XCTAssertThrowsError(try herd.moveAnimal(pigID: id, toFarmID: Farm.demo.id, toRoomID: room.id, date: date, now: date)) { XCTAssertEqual($0 as? FarmError, .missingRoom) }
        XCTAssertThrowsError(try herd.moveAnimal(pigID: id, toFarmID: second.id, toRoomID: room.id, date: date, now: date)) { XCTAssertEqual($0 as? FarmError, .invalidMovement) }
        XCTAssertThrowsError(try herd.moveAnimal(pigID: id, toFarmID: Farm.demo.id, toRoomID: nil, date: date.addingTimeInterval(-172800), now: date)) { XCTAssertEqual($0 as? FarmError, .invalidMovement) }
        XCTAssertThrowsError(try herd.add(Pig(tag: "BAD", breed: "Duroc", sex: .male, birthDate: date, weight: 12, farmID: Farm.demo.id, roomID: room.id), now: date)) { XCTAssertEqual($0 as? FarmError, .missingRoom) }
        XCTAssertEqual(herd, original)
    }
}
