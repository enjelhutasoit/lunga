import XCTest
@testable import FarmCore

final class ProcedureAndReminderTests: XCTestCase {
    func testProcedureRecordsPersistAndNormalize() throws {
        var herd = Herd.sample
        let id = herd.pigs[1].id
        let date = Date.now
        for kind in [LivestockProcedureKind.castration, .ironInjection, .tailProcedure, .feeding] {
            try herd.recordProcedure(pigID: id, procedure: LivestockProcedure(kind: kind, date: date, description: " Recorded observation ", feedKg: kind == .feeding ? 2 : nil), now: date)
        }
        try herd.recordProcedure(pigID: herd.pigs[0].id, procedure: LivestockProcedure(kind: .pregnancyLoss, date: date, description: "Recorded observation"), now: date)
        XCTAssertEqual(herd.pigs[1].procedures.count, 4)
        XCTAssertEqual(herd.pigs[1].procedures.last?.feedKg, 2)
        XCTAssertEqual(herd.pigs[1].procedures.first?.description, "Recorded observation")
        XCTAssertEqual(herd.pigs[0].procedures.first?.kind, .pregnancyLoss)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testInvalidProcedureIsAtomic() {
        var herd = Herd.sample
        let original = herd
        let id = herd.pigs[0].id
        let date = Date.now
        let invalid = [
            LivestockProcedure(kind: .castration, date: date, description: "Demo"),
            LivestockProcedure(kind: .feeding, date: date, description: "Demo"),
            LivestockProcedure(kind: .feeding, date: date, description: "Demo", feedKg: .infinity),
            LivestockProcedure(kind: .feeding, date: date, description: "Demo", feedKg: 0),
            LivestockProcedure(kind: .tailProcedure, date: date, description: "Demo", feedKg: 2),
            LivestockProcedure(kind: .ironInjection, date: date, description: " "),
            LivestockProcedure(kind: .tailProcedure, date: herd.pigs[0].birthDate.addingTimeInterval(-172800), description: "Demo")
        ]
        for item in invalid {
            XCTAssertThrowsError(try herd.recordProcedure(pigID: id, procedure: item, now: date)) {
                XCTAssertEqual($0 as? FarmError, .invalidProcedure)
            }
            XCTAssertEqual(herd, original)
        }
    }

    func testProcedureIdentityAndDispositionChronology() throws {
        var herd = Herd.sample
        let id = herd.pigs[0].id
        let now = Date.now
        let record = LivestockProcedure(kind: .feeding, date: now, description: "Demo", feedKg: 1)
        try herd.recordProcedure(pigID: id, procedure: record, now: now)
        XCTAssertThrowsError(try herd.recordProcedure(pigID: id, procedure: record, now: now)) { XCTAssertEqual($0 as? FarmError, .duplicateProcedure) }
        XCTAssertThrowsError(try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: now.addingTimeInterval(-172800), details: .death(type: "Demo", disease: nil, reason: "Demo")), now: now)) { XCTAssertEqual($0 as? FarmError, .invalidDisposition) }
        try herd.recordDisposition(pigID: id, disposition: AnimalDisposition(date: now, details: .death(type: "Demo", disease: nil, reason: "Demo")), now: now)
        let original = herd
        XCTAssertThrowsError(try herd.recordProcedure(pigID: id, procedure: LivestockProcedure(kind: .feeding, date: now, description: "Demo", feedKg: 1), now: now)) { XCTAssertEqual($0 as? FarmError, .inactiveAnimal) }
        XCTAssertEqual(herd, original)
    }

    func testReminderLifecycleAndPersistence() throws {
        var herd = Herd.sample
        let now = Date.now
        let first = FarmReminder(farmID: Farm.demo.id, title: " Check records ", due: now.addingTimeInterval(3600))
        let second = FarmReminder(farmID: Farm.demo.id, title: "Review records", due: now.addingTimeInterval(7200))
        try herd.addReminder(second, now: now)
        try herd.addReminder(first, now: now)
        XCTAssertEqual(herd.pendingReminders(now: now).map(\.id), [first.id, second.id])
        XCTAssertEqual(herd.pendingReminders(now: now).first?.title, "Check records")
        try herd.completeReminder(id: first.id)
        XCTAssertEqual(herd.pendingReminders(now: now).map(\.id), [second.id])
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
        try herd.removeReminder(id: second.id)
        XCTAssertTrue(herd.pendingReminders(now: now).isEmpty)
        XCTAssertEqual(herd.reminders.count, 1)
    }

    func testInvalidReminderIsAtomic() throws {
        var herd = Herd.sample
        let now = Date.now
        let first = FarmReminder(farmID: Farm.demo.id, title: "Demo", due: now.addingTimeInterval(3600))
        try herd.addReminder(first, now: now)
        let original = herd
        XCTAssertThrowsError(try herd.addReminder(first, now: now)) { XCTAssertEqual($0 as? FarmError, .duplicateReminder) }
        XCTAssertThrowsError(try herd.addReminder(FarmReminder(farmID: Farm.demo.id, title: " ", due: first.due), now: now)) { XCTAssertEqual($0 as? FarmError, .invalidReminder) }
        XCTAssertThrowsError(try herd.addReminder(FarmReminder(farmID: Farm.demo.id, title: "Demo", due: now), now: now)) { XCTAssertEqual($0 as? FarmError, .invalidReminder) }
        XCTAssertThrowsError(try herd.addReminder(FarmReminder(farmID: UUID(), title: "Demo", due: first.due), now: now)) { XCTAssertEqual($0 as? FarmError, .missingFarm) }
        XCTAssertThrowsError(try herd.completeReminder(id: UUID())) { XCTAssertEqual($0 as? FarmError, .missingReminder) }
        XCTAssertThrowsError(try herd.removeReminder(id: UUID())) { XCTAssertEqual($0 as? FarmError, .missingReminder) }
        XCTAssertEqual(herd, original)
    }

    func testPendingRemindersExcludeOverdueAndRespectSchedulingLimit() throws {
        var herd = Herd.sample
        let now = Date.now
        for index in (1...40).reversed() {
            try herd.addReminder(FarmReminder(farmID: Farm.demo.id, title: "Task \(index)", due: now.addingTimeInterval(Double(index) * 60)), now: now)
        }
        let pending = herd.pendingReminders(now: now)
        XCTAssertEqual(pending.count, 32)
        XCTAssertEqual(pending.first?.title, "Task 1")
        XCTAssertEqual(pending.last?.title, "Task 32")
        XCTAssertEqual(herd.pendingReminders(now: now.addingTimeInterval(60), limit: 1).first?.title, "Task 2")
        XCTAssertTrue(herd.pendingReminders(now: now, limit: 0).isEmpty)
    }

    func testLegacyRecordsDecodeWithoutNewFields() throws {
        let json = #"{"pigs":[{"id":"00000000-0000-0000-0000-000000000002","tag":"A","breed":"Duroc","sex":"Female","birthDate":0,"weight":12,"vaccinations":[]}]}"#
        let herd = try JSONDecoder().decode(Herd.self, from: Data(json.utf8))
        XCTAssertTrue(herd.reminders.isEmpty)
        XCTAssertTrue(herd.pigs[0].procedures.isEmpty)
    }
}
