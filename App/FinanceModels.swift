import Foundation

enum FarmCostKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case purchase = "Purchase", expense = "Other expense"
    var id: String { rawValue }
}

struct FarmCost: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var farmID: UUID
    var date: Date
    var kind: FarmCostKind
    var description: String
    var amountTZS: Int64
    var supplier: String? = nil
    var notes: String? = nil
}

struct FarmFinancialEntry: Identifiable, Equatable, Sendable {
    enum Kind: String, Sendable { case sale = "Animal sale", purchase = "Purchase", expense = "Other expense" }
    let id: UUID
    let date: Date
    let kind: Kind
    let description: String
    let amountTZS: Int64
}

struct FarmFinancialReport: Equatable, Sendable {
    let farmID: UUID
    let start: Date
    let end: Date
    let entries: [FarmFinancialEntry]

    private func total(_ kind: FarmFinancialEntry.Kind) -> Decimal {
        entries.filter { $0.kind == kind }.reduce(Decimal.zero) { $0 + Decimal($1.amountTZS) }
    }
    var sales: Decimal { total(.sale) }
    var purchases: Decimal { total(.purchase) }
    var expenses: Decimal { total(.expense) }
    var totalCosts: Decimal { purchases + expenses }
    var recordedBalance: Decimal { sales - totalCosts }
}

