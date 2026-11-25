import SwiftUI
import Charts
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import VisionKit
import AVFoundation
import Observation
import UniformTypeIdentifiers
import UserNotifications

@MainActor @Observable final class FarmStore {
    private(set) var herd: Herd
    private let file: URL
    var loadWarning: String?
    init() {
        file = URL.applicationSupportDirectory.appending(path: "pig-farm-demo.json")
        if FileManager.default.fileExists(atPath: file.path) {
            do { herd = try JSONDecoder().decode(Herd.self, from: Data(contentsOf: file)) }
            catch { herd = .sample; loadWarning = "Saved records could not be read. Changes are disabled to protect the original file." }
        } else { herd = .sample }
    }
    func add(_ pig: Pig) throws { var next = herd; try next.add(pig); try save(next) }
    func vaccinate(_ id: UUID, _ record: Vaccination) throws { var next = herd; try next.vaccinate(pigID: id, record: record); try save(next) }
    func medicate(_ id: UUID, _ record: Medication) throws { var next = herd; try next.medicate(pigID: id, record: record); try save(next) }
    func deworm(_ id: UUID, _ record: Deworming) throws { var next = herd; try next.deworm(pigID: id, record: record); try save(next) }
    func recordHealthCheck(_ id: UUID, _ record: HealthCheck) throws { var next = herd; try next.recordHealthCheck(pigID: id, record: record); try save(next) }
    func recordReproduction(_ id: UUID, _ record: ReproductionRecord) throws {
        var next = herd
        try next.recordReproduction(pigID: id, record: record)
        try save(next)
    }
    func addFarm(_ farm: Farm) throws { var next = herd; try next.addFarm(farm); try save(next) }
    func updateFarm(_ farm: Farm) throws { var next = herd; try next.updateFarm(farm); try save(next) }
    func addRoom(farmID: UUID, name: String) throws { var next = herd; try next.addRoom(farmID: farmID, name: name); try save(next) }
    func moveAnimal(_ id: UUID, farmID: UUID, roomID: UUID?, date: Date) throws {
        var next = herd
        try next.moveAnimal(pigID: id, toFarmID: farmID, toRoomID: roomID, date: date)
        try save(next)
    }
    func updateAnimalProfile(_ id: UUID, update: AnimalProfileUpdate) throws {
        var next = herd
        try next.updateAnimalProfile(pigID: id, update: update)
        try save(next)
    }
    func recordWeight(_ id: UUID, record: WeightRecord) throws {
        var next = herd
        try next.recordWeight(pigID: id, record: record)
        try save(next)
    }
    func recordDisposition(_ id: UUID, disposition: AnimalDisposition) throws {
        var next = herd
        try next.recordDisposition(pigID: id, disposition: disposition)
        try save(next)
    }
    func recordCost(_ cost: FarmCost) throws {
        var next = herd
        try next.recordCost(cost)
        try save(next)
    }
    func addListing(_ listing: AnimalListing) throws {
        var next = herd
        try next.addListing(listing)
        try save(next)
    }
    func removeListing(id: UUID) throws {
        var next = herd
        try next.removeListing(id: id)
        try save(next)
    }
    func placeDemoOrder(quantities: [String: Int]) throws {
        var next = herd
        try next.placeDemoOrder(quantities: quantities)
        try save(next)
    }
    func enterDemo(profile: DemoProfile, language: DemoLanguage) throws {
        var next = herd
        try next.enterDemo(profile: profile, language: language)
        try save(next)
    }
    func updateDemoProfile(_ profile: DemoProfile) throws {
        var next = herd
        try next.updateDemoProfile(profile)
        try save(next)
    }
    func setDemoLanguage(_ language: DemoLanguage) throws {
        var next = herd
        next.setDemoLanguage(language)
        try save(next)
    }
    func leaveDemo() throws {
        var next = herd
        next.leaveDemo()
        try save(next)
    }
    func recordProcedure(_ id: UUID, procedure: LivestockProcedure) throws {
        var next = herd
        try next.recordProcedure(pigID: id, procedure: procedure)
        try save(next)
    }
    func addReminder(_ reminder: FarmReminder) throws {
        var next = herd
        try next.addReminder(reminder)
        try save(next)
    }
    func completeReminder(id: UUID) throws {
        var next = herd
        try next.completeReminder(id: id)
        try save(next)
        FarmReminderNotifications.cancel(id: id)
    }
    func removeReminder(id: UUID) throws {
        var next = herd
        try next.removeReminder(id: id)
        try save(next)
        FarmReminderNotifications.cancel(id: id)
    }
    private func save(_ next: Herd) throws {
        if let loadWarning { throw NSError(domain: "FarmStore", code: 1, userInfo: [NSLocalizedDescriptionKey: loadWarning]) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: file, options: .atomic)
        herd = next
    }
}
