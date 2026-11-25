import Foundation

/// Codable file storage. The caller owns recovery policy and transaction boundaries.
struct LocalJSONStorage<Value: Codable> {
    let file: URL

    func load() throws -> Value? {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
        return try JSONDecoder().decode(Value.self, from: data)
    }

    func save(_ value: Value) throws {
        // Encode before touching the filesystem. A failed encoding preserves existing data.
        let data = try JSONEncoder().encode(value)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
    }
}
