import Foundation

enum DemoLanguage: String, Codable, CaseIterable, Sendable, Identifiable {
    case english = "en"
    case swahili = "sw"
    var id: String { rawValue }
    var title: String { self == .english ? "English" : "Kiswahili" }
    var locale: Locale { Locale(identifier: self == .english ? "en_TZ" : "sw_TZ") }
    func text(_ english: String, _ swahili: String) -> String {
        self == .english ? english : swahili
    }
}

struct DemoProfile: Codable, Equatable, Sendable {
    var displayName: String
    var farmRole: String? = nil

    func validated() throws -> Self {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw FarmError.invalidDemoProfile }
        let role = farmRole?.trimmingCharacters(in: .whitespacesAndNewlines)
        return DemoProfile(displayName: name, farmRole: role == "" ? nil : role)
    }
}

struct DemoPreferences: Codable, Equatable, Sendable {
    var language: DemoLanguage = .english
    private(set) var profile: DemoProfile?
    private(set) var hasCompletedOnboarding = false
    private(set) var isSessionActive = false

    mutating func enter(_ profile: DemoProfile) throws {
        let value = try profile.validated()
        self.profile = value
        hasCompletedOnboarding = true
        isSessionActive = true
    }
    mutating func updateProfile(_ profile: DemoProfile) throws {
        self.profile = try profile.validated()
    }
    mutating func leave() { isSessionActive = false }
}

