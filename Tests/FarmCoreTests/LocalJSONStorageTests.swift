import XCTest
@testable import FarmCore

final class LocalJSONStorageTests: XCTestCase {
    private struct Fixture: Codable, Equatable {
        var name: String
        var weight: Double
    }

    private func withStorage(_ run: (LocalJSONStorage<Fixture>) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("nested", isDirectory: true).appendingPathComponent("records.json")
        try run(LocalJSONStorage(file: file))
    }

    func testMissingFileReturnsNil() throws {
        try withStorage { storage in
            XCTAssertNil(try storage.load())
            XCTAssertFalse(FileManager.default.fileExists(atPath: storage.file.path))
        }
    }

    func testCreatesDirectoryAndReplacesSavedData() throws {
        try withStorage { storage in
            let first = Fixture(name: "First", weight: 10)
            let second = Fixture(name: "Second", weight: 20)
            try storage.save(first)
            XCTAssertEqual(try storage.load(), first)
            try storage.save(second)
            XCTAssertEqual(try storage.load(), second)
        }
    }

    func testCorruptDataThrowsWithoutModifyingOriginal() throws {
        try withStorage { storage in
            try storage.save(Fixture(name: "Demo", weight: 10))
            let corrupt = Data("invalid JSON".utf8)
            try corrupt.write(to: storage.file)
            XCTAssertThrowsError(try storage.load())
            XCTAssertEqual(try Data(contentsOf: storage.file), corrupt)
        }
    }

    func testFailedEncodingPreservesPreviousRecord() throws {
        try withStorage { storage in
            let original = Fixture(name: "Original", weight: 10)
            try storage.save(original)
            let bytes = try Data(contentsOf: storage.file)
            XCTAssertThrowsError(try storage.save(Fixture(name: "Invalid", weight: .infinity)))
            XCTAssertEqual(try storage.load(), original)
            XCTAssertEqual(try Data(contentsOf: storage.file), bytes)
        }
    }
}
