import XCTest
@testable import FarmCore

final class DemoPreferencesTests: XCTestCase {
    func testLegacyHerdUsesDefaultPreferences() throws {
        let herd = try JSONDecoder().decode(Herd.self, from: Data(#"{"pigs":[]}"#.utf8))
        XCTAssertEqual(herd.demoPreferences.language, .english)
        XCTAssertNil(herd.demoPreferences.profile)
        XCTAssertFalse(herd.demoPreferences.isSessionActive)
        XCTAssertFalse(herd.demoPreferences.hasCompletedOnboarding)
    }

    func testEnteringDemoNormalizesProfileAndPersistsSession() throws {
        var herd = Herd.sample
        let originalPigs = herd.pigs
        try herd.enterDemo(profile: DemoProfile(displayName: " Demo farmer ", farmRole: " Manager "), language: .swahili)
        let preferences = herd.demoPreferences
        XCTAssertEqual(preferences.profile, DemoProfile(displayName: "Demo farmer", farmRole: "Manager"))
        XCTAssertTrue(preferences.isSessionActive)
        XCTAssertTrue(preferences.hasCompletedOnboarding)
        XCTAssertEqual(preferences.language, .swahili)
        XCTAssertEqual(herd.pigs, originalPigs)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }

    func testInvalidProfileIsAtomic() throws {
        var herd = Herd.sample
        try herd.enterDemo(profile: DemoProfile(displayName: "Demo"), language: .english)
        let original = herd
        XCTAssertThrowsError(try herd.enterDemo(profile: DemoProfile(displayName: " \n "), language: .swahili)) {
            XCTAssertEqual($0 as? FarmError, .invalidDemoProfile)
        }
        XCTAssertThrowsError(try herd.updateDemoProfile(DemoProfile(displayName: " "))) {
            XCTAssertEqual($0 as? FarmError, .invalidDemoProfile)
        }
        XCTAssertEqual(herd, original)
    }

    func testProfileEditPreservesLanguageSessionAndFarmData() throws {
        var herd = Herd.sample
        try herd.enterDemo(profile: DemoProfile(displayName: "Before", farmRole: "Manager"), language: .swahili)
        let pigs = herd.pigs
        let farms = herd.farms
        try herd.updateDemoProfile(DemoProfile(displayName: " After ", farmRole: " "))
        XCTAssertEqual(herd.demoPreferences.profile, DemoProfile(displayName: "After"))
        XCTAssertEqual(herd.demoPreferences.language, .swahili)
        XCTAssertTrue(herd.demoPreferences.isSessionActive)
        XCTAssertEqual(herd.pigs, pigs)
        XCTAssertEqual(herd.farms, farms)
    }

    func testLeavingAndReenteringDemoPreservesWorkspace() throws {
        var herd = Herd.sample
        let profile = DemoProfile(displayName: "Demo")
        try herd.enterDemo(profile: profile, language: .english)
        let pigs = herd.pigs
        let farms = herd.farms
        herd.leaveDemo()
        XCTAssertFalse(herd.demoPreferences.isSessionActive)
        XCTAssertTrue(herd.demoPreferences.hasCompletedOnboarding)
        XCTAssertEqual(herd.demoPreferences.profile, profile)
        let decoded = try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd))
        XCTAssertFalse(decoded.demoPreferences.isSessionActive)
        try herd.enterDemo(profile: profile, language: .english)
        XCTAssertTrue(herd.demoPreferences.isSessionActive)
        XCTAssertEqual(herd.pigs, pigs)
        XCTAssertEqual(herd.farms, farms)
    }

    func testLanguageSelectionAndLocalizedCopy() throws {
        var herd = Herd.sample
        try herd.enterDemo(profile: DemoProfile(displayName: "Demo"), language: .english)
        herd.setDemoLanguage(.swahili)
        XCTAssertEqual(herd.demoPreferences.language, .swahili)
        XCTAssertEqual(herd.demoPreferences.language.text("Home", "Mwanzo"), "Mwanzo")
        XCTAssertEqual(DemoLanguage.english.text("Home", "Mwanzo"), "Home")
        XCTAssertEqual(DemoLanguage.swahili.locale.identifier, "sw_TZ")
        XCTAssertTrue(herd.demoPreferences.isSessionActive)
        XCTAssertEqual(try JSONDecoder().decode(Herd.self, from: JSONEncoder().encode(herd)), herd)
    }
}
