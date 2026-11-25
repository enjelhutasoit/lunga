import Foundation

enum Sex: String, Codable, CaseIterable, Sendable { case female = "Female", male = "Male" }
struct Vaccination: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var date: Date
    var notes: String
    var expiryDate: Date? = nil
    var quantityML: Double? = nil
    var withdrawalDays: Int? = nil
    var reason: String? = nil
    var vetName: String? = nil
    var vetPhone: String? = nil
    var costTZS: Double? = nil
}
struct Medication: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var drug: String
    var disease: String
    var date: Date
    var durationDays: Int? = nil
    var expiryDate: Date? = nil
    var quantityML: Double? = nil
    var withdrawalDays: Int? = nil
    var vetName: String? = nil
    var vetPhone: String? = nil
}
struct Deworming: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var drug: String
}
struct HealthCheck: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var symptoms: String
    var temperatureC: Double? = nil
    var comment: String? = nil
}
struct HealthActivity: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable { case vaccination = "Vaccination", medication = "Medication", deworming = "Deworming", check = "Health check" }
    let id: UUID
    let pigID: UUID
    let tag: String
    let date: Date
    let kind: Kind
    let summary: String
}
